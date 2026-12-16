require "test_helper"

class Api::FinesControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get "/api/fines"

    assert_response :unauthorized
  end

  test "forbids a member who is not active" do
    user = create_user
    create_member(user: user, status: "suspended")

    sign_in_as(user)

    get "/api/fines"

    assert_response :forbidden
  end

  test "returns only the authenticated member's fines" do
    user = create_user
    member = create_member(user: user)

    other_user = create_user
    other_member = create_member(user: other_user)

    own_fine = create_fine(
      member: member,
      contribution_month: Date.new(2026, 11, 1),
      assessed_on: Date.new(2026, 11, 6)
    )

    create_fine(
      member: other_member,
      contribution_month: Date.new(2026, 11, 1),
      assessed_on: Date.new(2026, 11, 6)
    )

    sign_in_as(user)

    get "/api/fines"

    assert_response :success

    fines = response.parsed_body.fetch("fines")

    assert_equal 1, fines.length
    assert_equal own_fine.id, fines.first.fetch("id")
  end

  test "returns paid partially paid and unpaid fines newest first" do
    user = create_user
    member = create_member(user: user)

    older_fine = create_fine(
      member: member,
      contribution_month: Date.new(2026, 10, 1),
      assessed_on: Date.new(2026, 10, 6)
    )

    partially_paid_fine = create_fine(
      member: member,
      contribution_month: Date.new(2026, 11, 1),
      assessed_on: Date.new(2026, 11, 6)
    )

    unpaid_fine = create_fine(
      member: member,
      contribution_month: Date.new(2026, 12, 1),
      assessed_on: Date.new(2026, 12, 6)
    )

    create_verified_payment(member: member, amount: 150)

    sign_in_as(user)

    get "/api/fines"

    assert_response :success

    fines = response.parsed_body.fetch("fines")

    assert_equal 3, fines.length

    # The newest fine appears first.
    assert_equal [
      unpaid_fine.id,
      partially_paid_fine.id,
      older_fine.id
    ], fines.map { |fine| fine.fetch("id") }

    fines_by_id = fines.index_by { |fine| fine.fetch("id") }

    newest_fine_data = fines_by_id.fetch(unpaid_fine.id)

    assert_equal "100.00", newest_fine_data.fetch("amount")
    assert_equal "2026-12-06", newest_fine_data.fetch("assessed_on")
    assert_equal "2026-12-01", newest_fine_data.fetch("contribution_month")

    # The oldest fine was fully paid.
    assert_equal "100.00",
                 fines_by_id.fetch(older_fine.id).fetch("amount_paid")

    assert_equal "0.00",
                 fines_by_id.fetch(older_fine.id).fetch("outstanding_balance")

    # The second fine received a partial payment.
    assert_equal "50.00",
                 fines_by_id.fetch(partially_paid_fine.id).fetch("amount_paid")

    assert_equal "50.00",
                 fines_by_id.fetch(partially_paid_fine.id).fetch("outstanding_balance")

    # The newest fine remains unpaid.
    assert_equal "0.00",
                 fines_by_id.fetch(unpaid_fine.id).fetch("amount_paid")

    assert_equal "100.00",
                 fines_by_id.fetch(unpaid_fine.id).fetch("outstanding_balance")
  end

  private

  def create_user
    User.create!(
      email_address: "fine-#{SecureRandom.hex(4)}@example.com",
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

  def create_contribution(member:, contribution_month:)
    MonthlyContribution.create!(
      member: member,
      contribution_month: contribution_month,
      amount_due: 2000
    )
  end

  def create_fine(member:, contribution_month:, assessed_on:)
    contribution = create_contribution(
      member: member,
      contribution_month: contribution_month
    )

    Fine.create!(
      member: member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: assessed_on
    )
  end

  def create_verified_payment(member:, amount:)
    payment = Payment.create!(
      member: member,
      amount: amount,
      payment_date: Date.current,
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: member,
      amount: amount
    )

    payment.review!(
      actual_amount: amount,
      reviewer: member
    )

    payment
  end
end
