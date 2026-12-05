
require "test_helper"

class PaymentAllocationTest < ActiveSupport::TestCase
  setup do
    @member = Member.create!(
      user: User.create!(
        email_address: "allocation_test@example.com",
        password: "password123",
        password_confirmation: "password123"
      ),
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: "active"
    )

    @contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 2000
    )

    @payment = Payment.create!(
      member: @member,
      amount: 3000,
      payment_date: Date.current,
      payment_method: "mpesa"
    )

    @distribution = @payment.payment_distributions.create!(
      member: @member,
      amount: 3000
    )

    @payment.review!(
      actual_amount: 3000,
      reviewer: @member
    )
  end

  test "valid allocation belongs to a payment and monthly contribution" do
    allocation = @payment.payment_allocations.first

    assert allocation.valid?
    assert_equal @payment, allocation.payment
    assert_equal @contribution, allocation.allocatable
    assert_equal @distribution, allocation.payment_distribution
  end

  test "allocation must belong to a payment" do
    allocation = PaymentAllocation.new(
      payment_distribution: @distribution,
      allocatable: @contribution,
      amount: 100
    )

    assert_not allocation.valid?
  end


  test "unsupported allocatable type is rejected without raising an exception" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: @member.user,
      amount: 100
    )

    assert_not allocation.valid?

    assert_includes allocation.errors[:allocatable],
                    "must be a fine or monthly contribution"
  end


  test "allocation amount must be greater than zero" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: @contribution,
      amount: 0
    )

    assert_not allocation.valid?
  end

  test "allocation can be retrieved through its payment" do
    allocation = @payment.payment_allocations.first

    assert_includes @payment.payment_allocations, allocation
  end

  test "rejected payment cannot be allocated" do
    payment = Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.current,
      payment_method: "mpesa"
    )

    distribution = payment.payment_distributions.create!(
      member: @member,
      amount: 2000
    )

    payment.review!(
      actual_amount: 1500,
      reviewer: @member
    )

    allocation = PaymentAllocation.new(
      payment: payment,
      payment_distribution: distribution,
      allocatable: @contribution,
      amount: 100
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:payment],
                    "must be verified before allocation"
  end

  test "cannot allocate more than the payment amount" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: @contribution,
      amount: 1001
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:amount],
                    "exceeds the remaining payment balance"
  end

  test "cannot allocate more than the contribution amount due" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: @contribution,
      amount: 1
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:amount],
                    "exceeds the outstanding obligation balance"
  end


  test "cannot overpay a contribution using payment allocation and member credit" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: 2000
    )

    # The setup payment left KSh 1,000 as member credit.
    # Apply that credit to this contribution.
    MemberCreditDebitService.new(
      member: @member,
      monthly_contribution: contribution,
      amount: 1000
    ).call

    # Only KSh 1,000 remains outstanding.
    assert_equal 1000, contribution.outstanding_balance

    # Attempt to allocate another KSh 1,001.
    allocation = PaymentAllocation.new(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: contribution,
      amount: 1001
    )

    assert_not allocation.valid?

    assert_includes allocation.errors[:amount],
                    "exceeds the outstanding obligation balance"
  end


  test "can allocate one payment across multiple contributions" do
    recipient_user = User.create!(
      email_address: "recipient-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    recipient = Member.create!(
      user: recipient_user,
      full_name: "Another Member",
      phone_number: "0712345679",
      date_joined: Date.current,
      status: "active"
    )

    first_contribution = MonthlyContribution.create!(
      member: recipient,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: 1500
    )

    second_contribution = MonthlyContribution.create!(
      member: recipient,
      contribution_month: Date.new(2027, 2, 1),
      amount_due: 1500
    )

    payment = Payment.create!(
      member: @member,
      amount: 3000,
      payment_date: Date.current,
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: recipient,
      amount: 3000
    )

    payment.review!(
      actual_amount: 3000,
      reviewer: @member
    )

    allocations = payment.payment_allocations.order(:id)

    assert_equal 2, allocations.count
    assert_equal [ first_contribution.id, second_contribution.id ],
                allocations.pluck(:allocatable_id)
    assert_equal 3000, allocations.sum(:amount)
  end

  test "payment distribution cannot be processed twice" do
    allocations_before = PaymentAllocation.count
    credits_before = MemberCreditTransaction.count

    service = PaymentAllocationService.new(
      payment_distribution: @distribution
    )

    assert_raises(RuntimeError) do
      service.call
    end

    assert_equal allocations_before, PaymentAllocation.count
    assert_equal credits_before, MemberCreditTransaction.count
  end


  test "updating an allocation does not count its existing amount twice" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: 2000
    )

    allocation = PaymentAllocation.create!(
      payment: @payment,
      payment_distribution: @distribution,
      allocatable: contribution,
      amount: 500
    )

    allocation.amount = 1000

    assert allocation.valid?, allocation.errors.full_messages.to_sentence
  end

  test "persisted payment allocations cannot be updated or deleted" do
    allocation = @payment.payment_allocations.first
    original_amount = allocation.amount

    assert_not allocation.update(amount: original_amount - 100)
    assert_includes allocation.errors[:base],
                    "Payment allocations cannot be modified"

    assert_not allocation.destroy
    assert_includes allocation.errors[:base],
                    "Payment allocations cannot be deleted"

    allocation.reload
    assert_equal original_amount, allocation.amount
  end


  test "allocates to fines before contributions and pays older fines first" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 10, 1),
      amount_due: 2000
    )

    older_fine = Fine.create!(
      member: @member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.new(2026, 10, 6)
    )

    newer_fine = Fine.create!(
      member: @member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.new(2026, 10, 7)
    )

    payment = Payment.create!(
      member: @member,
      amount: 150,
      payment_date: Date.current,
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: 150
    )

    payment.review!(
      actual_amount: 150,
      reviewer: @member
    )

    allocations = payment.payment_allocations.order(:id)

    assert_equal [ older_fine, newer_fine ],
                allocations.map(&:allocatable)

    assert_equal [ 100, 50 ], allocations.pluck(:amount)

    assert_equal 0, older_fine.outstanding_balance
    assert_equal 50, newer_fine.outstanding_balance
    assert_equal 2000, contribution.outstanding_balance
  end
end
