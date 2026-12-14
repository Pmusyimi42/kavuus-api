require "test_helper"

class Api::ReceivedPaymentsControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get "/api/payments/received"

    assert_response :unauthorized
  end

  test "forbids a member who is not active" do
    user = create_user
    create_member(user: user, status: "suspended")

    sign_in_as(user)

    get "/api/payments/received"

    assert_response :forbidden
  end

  test "returns only distributions belonging to the authenticated member" do
    user = create_user
    recipient = create_member(user: user)

    other_recipient = create_member(user: create_user)
    payer = create_member(user: create_user)

    payment = create_payment(
      payer: payer,
      amount: 1000
    )

    own_distribution = payment.payment_distributions.create!(
      member: recipient,
      amount: 600
    )

    payment.payment_distributions.create!(
      member: other_recipient,
      amount: 400
    )

    sign_in_as(user)

    get "/api/payments/received"

    assert_response :success

    received_payments = response.parsed_body.fetch("received_payments")

    assert_equal 1, received_payments.length
    assert_equal own_distribution.id,
                 received_payments.first.fetch("id")
    assert_equal "600.00",
                 received_payments.first.fetch("distribution_amount")
  end

  test "returns payer details and verified payment allocation breakdown" do
    user = create_user
    recipient = create_member(user: user)
    payer = create_member(user: create_user)

    contribution = MonthlyContribution.create!(
      member: recipient,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 1000
    )

    Fine.create!(
      member: recipient,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.new(2026, 12, 6)
    )

    payment = create_payment(
      payer: payer,
      amount: 1600,
      payment_date: Date.new(2026, 12, 10)
    )

    distribution = payment.payment_distributions.create!(
      member: recipient,
      amount: 1600
    )

    payment.review!(
      actual_amount: 1600,
      reviewer: payer
    )

    sign_in_as(user)

    get "/api/payments/received"

    assert_response :success

    item = response.parsed_body.fetch("received_payments").first

    assert_equal distribution.id, item.fetch("id")
    assert_equal payment.id, item.fetch("payment_id")
    assert_equal payer.full_name, item.fetch("payer_name")
    assert_equal payer.membership_number,
                 item.fetch("payer_membership_number")

    assert_equal "2026-12-10", item.fetch("payment_date")
    assert_equal "mpesa", item.fetch("payment_method")
    assert_equal "verified", item.fetch("status")

    assert_equal "1600.00", item.fetch("distribution_amount")
    assert_equal "100.00", item.fetch("allocated_to_fines")
    assert_equal "1000.00", item.fetch("allocated_to_contributions")
    assert_equal "500.00", item.fetch("credited_amount")
  end

  test "returns pending verified and rejected distributions newest first" do
    user = create_user
    recipient = create_member(user: user)
    payer = create_member(user: create_user)

    pending_payment = create_payment(
      payer: payer,
      amount: 500,
      payment_date: Date.new(2026, 10, 1)
    )

    pending_payment.payment_distributions.create!(
      member: recipient,
      amount: 500
    )

    verified_payment = create_payment(
      payer: payer,
      amount: 1000,
      payment_date: Date.new(2026, 11, 1)
    )

    verified_payment.payment_distributions.create!(
      member: recipient,
      amount: 1000
    )

    verified_payment.review!(
      actual_amount: 1000,
      reviewer: payer
    )

    rejected_payment = create_payment(
      payer: payer,
      amount: 300,
      payment_date: Date.new(2026, 12, 1)
    )

    rejected_payment.payment_distributions.create!(
      member: recipient,
      amount: 300
    )

    rejected_payment.review!(
      actual_amount: 250,
      reviewer: payer
    )

    sign_in_as(user)

    get "/api/payments/received"

    assert_response :success

    received_payments = response.parsed_body.fetch("received_payments")

    assert_equal [
      rejected_payment.id,
      verified_payment.id,
      pending_payment.id
    ], received_payments.map { |item| item.fetch("payment_id") }

    payments_by_id = received_payments.index_by do |item|
      item.fetch("payment_id")
    end

    assert_equal "rejected",
                 payments_by_id.fetch(rejected_payment.id).fetch("status")

    assert_equal "verified",
                 payments_by_id.fetch(verified_payment.id).fetch("status")

    assert_equal "pending",
                 payments_by_id.fetch(pending_payment.id).fetch("status")

    # Pending and rejected payments must not show successful allocations.
    [ rejected_payment, pending_payment ].each do |payment|
      item = payments_by_id.fetch(payment.id)

      assert_equal "0.00", item.fetch("allocated_to_fines")
      assert_equal "0.00", item.fetch("allocated_to_contributions")
      assert_equal "0.00", item.fetch("credited_amount")
    end
  end

  private

  def create_user
    User.create!(
      email_address: "received-payment-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )
  end

  def create_member(user:, status: "active")
    Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: status
    )
  end

  def create_payment(payer:, amount:, payment_date: Date.current)
    Payment.create!(
      member: payer,
      amount: amount,
      payment_date: payment_date,
      payment_method: "mpesa"
    )
  end
end
