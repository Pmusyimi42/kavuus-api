require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email_address: "member-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: @user,
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: "active"
    )
  end

  def valid_payment_attributes
    {
      member: @member,
      amount: 1000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    }
  end

  test "valid pending payment" do
    payment = Payment.new(valid_payment_attributes)

    assert payment.valid?
  end

  test "payment amount must be greater than zero" do
    payment = Payment.new(valid_payment_attributes.merge(amount: 0))

    assert_not payment.valid?
  end

  test "payment method must be supported" do
    payment = Payment.new(
      valid_payment_attributes.merge(payment_method: "cheque")
    )

    assert_not payment.valid?
  end

  test "payment status must be supported" do
    payment = Payment.new(
      valid_payment_attributes.merge(status: "unknown")
    )

    assert_not payment.valid?
  end

  test "verified payment requires verifier and verification date" do
    payment = Payment.new(
      valid_payment_attributes.merge(status: "verified")
    )

    assert_not payment.valid?
  end

  test "rejected payment cannot have verification details" do
    payment = Payment.new(
      valid_payment_attributes.merge(
        status: "rejected",
        verified_at: Time.current,
        verifier: @member
      )
    )

    assert_not payment.valid?
  end

  test "pending payment can be verified and allocated" do
    payment = Payment.create!(valid_payment_attributes)

    payment.payment_distributions.create!(
      member: @member,
      amount: 1000
    )

    result = payment.review!(
      actual_amount: 1000,
      reviewer: @member
    )

    assert_equal :verified, result
    assert_equal "verified", payment.status
    assert_equal @member, payment.reviewer
    assert_equal @member, payment.verifier
    assert_not_nil payment.reviewed_at
    assert_not_nil payment.verified_at

    assert_equal 1000, @member.member_credit_transactions
                                .where(payment: payment, transaction_type: "credit")
                                .sum(:amount)
  end


test "payment review rolls back all allocations if a later distribution fails" do
  contribution = MonthlyContribution.create!(
    member: @member,
    contribution_month: Date.new(2027, 1, 1),
    amount_due: 500
  )

  other_user = User.create!(
    email_address: "rollback-#{SecureRandom.hex(4)}@example.com",
    password: "password123",
    password_confirmation: "password123"
  )

  other_member = Member.create!(
    user: other_user,
    full_name: "Second Recipient",
    phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
    date_joined: Date.current,
    status: "active"
  )

  payment = Payment.create!(valid_payment_attributes)

  payment.update!(amount: 1000)

  payment.payment_distributions.create!(
    member: @member,
    amount: 500
  )

  payment.payment_distributions.create!(
    member: other_member,
    amount: 500
  )

  original_new = PaymentAllocationService.method(:new)
  service_count = 0

  begin
    PaymentAllocationService.define_singleton_method(:new) do |payment_distribution:|
      service_count += 1

      service = original_new.call(
        payment_distribution: payment_distribution
      )

      if service_count == 2
        service.define_singleton_method(:call) do
          raise "Simulated allocation failure"
        end
      end

      service
    end

    assert_raises(RuntimeError) do
      payment.review!(
        actual_amount: 1000,
        reviewer: @member
      )
    end
  ensure
    PaymentAllocationService.define_singleton_method(:new, original_new)
  end

  payment.reload

  assert_equal "pending", payment.status
  assert_nil payment.received_amount
  assert_nil payment.verified_at
  assert_nil payment.reviewed_at

  assert_equal 0, PaymentAllocation.where(payment: payment).count
  assert_equal 0, MemberCreditTransaction.where(payment: payment).count

  assert_equal 0, contribution.reload.amount_paid
end


  test "payment is rejected when actual amount differs from declared amount" do
    payment = Payment.create!(valid_payment_attributes)

    payment.payment_distributions.create!(
      member: @member,
      amount: 1000
    )

    result = payment.review!(
      actual_amount: 800,
      reviewer: @member
    )

    assert_equal :rejected, result
    assert_equal "rejected", payment.status
    assert_equal 800, payment.received_amount
    assert_equal @member, payment.reviewer
    assert_not_nil payment.reviewed_at
    assert_nil payment.verifier
    assert_nil payment.verified_at
    assert_empty payment.payment_allocations
    assert_empty MemberCreditTransaction.where(payment: payment)
  end

  test "verified payment cannot be reviewed again" do
    payment = Payment.create!(valid_payment_attributes)

    payment.payment_distributions.create!(
      member: @member,
      amount: 1000
    )

    payment.review!(actual_amount: 1000, reviewer: @member)

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.review!(actual_amount: 1000, reviewer: @member)
    end
  end

  test "rejected payment cannot be reviewed again" do
    payment = Payment.create!(valid_payment_attributes)

    payment.review!(
      actual_amount: 800,
      reviewer: @member
    )

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.review!(actual_amount: 1000, reviewer: @member)
    end
  end

  test "payment cannot be verified when distributions do not match payment amount" do
    payment = Payment.create!(valid_payment_attributes)

    payment.payment_distributions.create!(
      member: @member,
      amount: 900
    )

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.review!(
        actual_amount: 1000,
        reviewer: @member
      )
    end

    payment.reload

    assert_equal "pending", payment.status
    assert_nil payment.verified_at
    assert_nil payment.reviewer
    assert_nil payment.received_amount
    assert_empty payment.payment_allocations
  end

  test "verified payment cannot be modified" do
    payment = Payment.create!(valid_payment_attributes)

    payment.payment_distributions.create!(
      member: @member,
      amount: 1000
    )

    payment.review!(actual_amount: 1000, reviewer: @member)

    assert_not payment.update(amount: 1500)

    payment.reload
    assert_equal 1000, payment.amount
    assert_equal "verified", payment.status
  end

  test "rejected payment cannot be modified" do
    payment = Payment.create!(valid_payment_attributes)

    payment.review!(actual_amount: 800, reviewer: @member)

    assert_not payment.update(amount: 1500)

    payment.reload
    assert_equal 1000, payment.amount
    assert_equal "rejected", payment.status
  end

  test "pending payment cannot be verified through a direct update" do
    payment = Payment.create!(valid_payment_attributes)

    assert_not payment.update(status: "verified")

    payment.reload
    assert_equal "pending", payment.status
  end

  test "pending payment cannot be rejected through a direct update" do
    payment = Payment.create!(valid_payment_attributes)

    assert_not payment.update(status: "rejected")

    payment.reload
    assert_equal "pending", payment.status
  end

  test "pending payment can be modified before review" do
    payment = Payment.create!(valid_payment_attributes)

    assert payment.update(amount: 1500)

    payment.reload

    assert_equal 1500, payment.amount
    assert_equal "pending", payment.status
  end

  test "payment review rolls back completely when allocation fails midway" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 2000
    )

    payment = Payment.create!(
      valid_payment_attributes.merge(amount: 2500)
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: 2500
    )

    original_create = MemberCreditTransaction.method(:create!)

    MemberCreditTransaction.define_singleton_method(:create!) do |*args, **kwargs, &block|
      raise "Simulated credit recording failure"
    end

    begin
      assert_raises(RuntimeError) do
        payment.review!(
          actual_amount: 2500,
          reviewer: @member
        )
      end
    ensure
      MemberCreditTransaction.define_singleton_method(
        :create!,
        original_create
      )
    end

    payment.reload
    contribution.reload

    assert_equal "pending", payment.status
    assert_nil payment.received_amount
    assert_nil payment.verified_at
    assert_nil payment.reviewed_at
    assert_nil payment.reviewed_by_id
    assert_nil payment.verified_by_id

    assert_equal 0, payment.payment_allocations.count
    assert_equal 0, MemberCreditTransaction.where(payment: payment).count

    assert_equal 2000, contribution.outstanding_balance
  end

  test "payment cannot be reviewed with a nil or negative actual amount" do
    [ nil, -100 ].each do |actual_amount|
      payment = Payment.create!(valid_payment_attributes)

      assert_raises(ActiveRecord::RecordInvalid) do
        payment.review!(
          actual_amount: actual_amount,
          reviewer: @member
        )
      end

      payment.reload

      assert_equal "pending", payment.status
      assert_nil payment.received_amount
      assert_nil payment.reviewed_at
    end
  end
end
