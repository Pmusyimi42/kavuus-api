require "test_helper"

class Api::PaymentsControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get "/api/payments"

    assert_response :unauthorized
  end

  test "forbids a member who is not active" do
    user = create_user
    create_member(user: user, status: "suspended")

    sign_in_as(user)

    get "/api/payments"

    assert_response :forbidden
  end

  test "returns only payments submitted by the authenticated member" do
    user = create_user
    member = create_member(user: user)

    other_user = create_user
    other_member = create_member(user: other_user)

    own_payment = create_payment(
      member: member,
      amount: 2000
    )

    create_payment(
      member: other_member,
      amount: 3000
    )

    sign_in_as(user)

    get "/api/payments"

    assert_response :success

    payments = response.parsed_body.fetch("payments")

    assert_equal 1, payments.length
    assert_equal own_payment.id, payments.first.fetch("id")
  end

  test "returns payment details and recipient distributions" do
    user = create_user
    payer = create_member(user: user)

    first_recipient = create_member(user: create_user)
    second_recipient = create_member(user: create_user)

    payment = create_payment(
      member: payer,
      amount: 2000,
      payment_date: Date.new(2026, 12, 10),
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: first_recipient,
      amount: 1500
    )

    payment.payment_distributions.create!(
      member: second_recipient,
      amount: 500
    )

    sign_in_as(user)

    get "/api/payments"

    assert_response :success

    item = response.parsed_body.fetch("payments").first

    assert_equal payment.id, item.fetch("id")
    assert_equal "2000.00", item.fetch("amount")
    assert_nil item.fetch("received_amount")
    assert_equal "2026-12-10", item.fetch("payment_date")
    assert_equal "mpesa", item.fetch("payment_method")
    assert_equal "pending", item.fetch("status")

    distributions = item.fetch("distributions")

    assert_equal 2, distributions.length

    distributions_by_member = distributions.index_by do |distribution|
      distribution.fetch("member_id")
    end

    first = distributions_by_member.fetch(first_recipient.id)
    second = distributions_by_member.fetch(second_recipient.id)

    assert_equal first_recipient.full_name, first.fetch("member_name")
    assert_equal first_recipient.membership_number,
                 first.fetch("membership_number")
    assert_equal "1500.00", first.fetch("amount")

    assert_equal second_recipient.full_name, second.fetch("member_name")
    assert_equal second_recipient.membership_number,
                 second.fetch("membership_number")
    assert_equal "500.00", second.fetch("amount")
  end

  test "returns pending verified and rejected payments newest first" do
    user = create_user
    member = create_member(user: user)
    recipient = create_member(user: create_user)

    pending_payment = create_payment(
      member: member,
      amount: 1000,
      payment_date: Date.new(2026, 10, 1)
    )

    pending_payment.payment_distributions.create!(
      member: recipient,
      amount: 1000
    )

    verified_payment = create_payment(
      member: member,
      amount: 2000,
      payment_date: Date.new(2026, 11, 1)
    )

    verified_payment.payment_distributions.create!(
      member: recipient,
      amount: 2000
    )

    verified_payment.review!(
      actual_amount: 2000,
      reviewer: member
    )

    rejected_payment = create_payment(
      member: member,
      amount: 3000,
      payment_date: Date.new(2026, 12, 1)
    )

    rejected_payment.payment_distributions.create!(
      member: recipient,
      amount: 3000
    )

    rejected_payment.review!(
      actual_amount: 2500,
      reviewer: member
    )

    sign_in_as(user)

    get "/api/payments"

    assert_response :success

    payments = response.parsed_body.fetch("payments")

    assert_equal [
      rejected_payment.id,
      verified_payment.id,
      pending_payment.id
    ], payments.map { |payment| payment.fetch("id") }

    payments_by_id = payments.index_by { |payment| payment.fetch("id") }

    assert_equal "rejected",
                 payments_by_id.fetch(rejected_payment.id).fetch("status")

    assert_equal "2500.00",
                 payments_by_id.fetch(rejected_payment.id).fetch("received_amount")

    assert_equal "verified",
                 payments_by_id.fetch(verified_payment.id).fetch("status")

    assert_equal "2000.00",
                 payments_by_id.fetch(verified_payment.id).fetch("received_amount")

    assert_equal "pending",
                 payments_by_id.fetch(pending_payment.id).fetch("status")

    assert_nil payments_by_id.fetch(pending_payment.id).fetch("received_amount")
  end

  private

  def create_user
    User.create!(
      email_address: "payment-#{SecureRandom.hex(4)}@example.com",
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

  def create_payment(
    member:,
    amount:,
    payment_date: Date.current,
    payment_method: "mpesa"
  )
    Payment.create!(
      member: member,
      amount: amount,
      payment_date: payment_date,
      payment_method: payment_method
    )
  end
end
