require "test_helper"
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

   test "pending payment can be verified" do
    payment = Payment.create!(valid_payment_attributes)

    payment.verify!(verifier: @member)

    assert_equal "verified", payment.status
    assert_equal @member, payment.verifier
    assert_not_nil payment.verified_at
  end

  test "pending payment can be rejected" do
    payment = Payment.create!(valid_payment_attributes)

    payment.reject!

    assert_equal "rejected", payment.status
    assert_nil payment.verified_at
    assert_nil payment.verifier
  end

  test "verified payment cannot be verified again" do
    payment = Payment.create!(valid_payment_attributes)
    payment.verify!(verifier: @member)

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.verify!(verifier: @member)
    end
  end

  test "rejected payment cannot be verified" do
    payment = Payment.create!(valid_payment_attributes)
    payment.reject!

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.verify!(verifier: @member)
    end
  end

  test "verified payment cannot be rejected" do
    payment = Payment.create!(valid_payment_attributes)
    payment.verify!(verifier: @member)

    assert_raises(ActiveRecord::RecordInvalid) do
      payment.reject!
    end
  end
end
