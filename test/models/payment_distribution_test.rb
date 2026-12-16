require "test_helper"

class PaymentDistributionTest < ActiveSupport::TestCase
  setup do
    @payer = create_member("Payer")
    @recipient = create_member("Recipient")

    @payment = Payment.create!(
      member: @payer,
      amount: 2000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )
  end

  def create_member(name)
    user = User.create!(
      email_address: "#{name.downcase}-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    Member.create!(
      user: user,
      full_name: name,
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )
  end

  test "valid payment distribution" do
    distribution = PaymentDistribution.new(
      payment: @payment,
      member: @recipient,
      amount: 2000
    )

    assert distribution.valid?
  end

  test "distribution amount must be greater than zero" do
    distribution = PaymentDistribution.new(
      payment: @payment,
      member: @recipient,
      amount: 0
    )

    assert_not distribution.valid?
  end

  test "recipient cannot appear twice in the same payment" do
    PaymentDistribution.create!(
      payment: @payment,
      member: @recipient,
      amount: 1000
    )

    duplicate = PaymentDistribution.new(
      payment: @payment,
      member: @recipient,
      amount: 1000
    )

    assert_not duplicate.valid?
  end

  test "recipient can receive distributions from different payments" do
    PaymentDistribution.create!(
      payment: @payment,
      member: @recipient,
      amount: 1000
    )

    another_payment = Payment.create!(
      member: @payer,
      amount: 1000,
      payment_date: Date.current,
      payment_method: "cash",
      status: "pending"
    )

    distribution = PaymentDistribution.new(
      payment: another_payment,
      member: @recipient,
      amount: 1000
    )

    assert distribution.valid?
  end

  test "distribution cannot be created for a verified payment" do
    @payment.payment_distributions.create!(
      member: @recipient,
      amount: 2000
    )

    @payment.review!(
      actual_amount: 2000,
      reviewer: @payer
    )

    another_recipient = create_member("Another Recipient")

    distribution = PaymentDistribution.new(
      payment: @payment,
      member: another_recipient,
      amount: 1000
    )

    assert_not distribution.valid?
  end

  test "distribution cannot be changed after payment verification" do
    distribution = PaymentDistribution.create!(
      payment: @payment,
      member: @recipient,
      amount: 2000
    )

    @payment.review!(
      actual_amount: 2000,
      reviewer: @payer
    )

    distribution.amount = 1500

    assert_not distribution.valid?
  end

  test "distribution cannot be created for a rejected payment" do
    @payment.review!(
      actual_amount: 1500,
      reviewer: @payer
    )

    distribution = PaymentDistribution.new(
      payment: @payment,
      member: @recipient,
      amount: 2000
    )

    assert_not distribution.valid?
  end

  test "distribution cannot be deleted after payment verification" do
    distribution = PaymentDistribution.create!(
      payment: @payment,
      member: @recipient,
      amount: 2000
    )

  @payment.review!(
    actual_amount: 2000,
    reviewer: @payer
  )

    assert_not distribution.destroy
    assert PaymentDistribution.exists?(distribution.id)
  end
end
