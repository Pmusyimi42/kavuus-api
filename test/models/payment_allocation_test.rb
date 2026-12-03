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
    amount: 2000,
    payment_date: Date.current,
    payment_method: "mpesa",
    status: "pending"
  )

@payment.verify!(verifier: @member)
  end

  test "valid allocation belongs to a payment and monthly contribution" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 1000
    )

    assert allocation.valid?
  end

  test "allocation must belong to a payment" do
    allocation = PaymentAllocation.new(
      allocatable: @contribution,
      amount: 1000
    )

    assert_not allocation.valid?
  end

  test "allocation amount must be greater than zero" do
    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 0
    )

    assert_not allocation.valid?
  end

  test "allocation can be retrieved through its payment" do
    allocation = PaymentAllocation.create!(
      payment: @payment,
      allocatable: @contribution,
      amount: 1000
    )

    assert_includes @payment.payment_allocations, allocation
  end

  test "rejected payment cannot be allocated" do
    payment = Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )

    payment.reject!

    allocation = PaymentAllocation.new(
      payment: payment,
      allocatable: @contribution,
      amount: 1000
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:payment],
                    "must be verified before allocation"
  end

  test "cannot allocate more than the payment amount" do
    PaymentAllocation.create!(
      payment: @payment,
      allocatable: @contribution,
      amount: 1500
    )

    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 600
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:amount],
                    "exceeds the remaining payment balance"
  end

  test "can allocate the full payment across multiple allocations" do
    PaymentAllocation.create!(
      payment: @payment,
      allocatable: @contribution,
      amount: 1200
    )

    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 800
    )

    assert allocation.valid?
  end

  test "cannot allocate more than the contribution amount due" do
    PaymentAllocation.create!(
      payment: @payment,
      allocatable: @contribution,
      amount: 1500
    )

    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 600
    )

    assert_not allocation.valid?
    assert_includes allocation.errors[:amount],
                    "exceeds the outstanding contribution balance"
  end

  test "can clear a contribution through multiple allocations" do
    PaymentAllocation.create!(
      payment: @payment,
      allocatable: @contribution,
      amount: 1200
    )

    allocation = PaymentAllocation.new(
      payment: @payment,
      allocatable: @contribution,
      amount: 800
    )

    assert allocation.valid?
  end
end
