require "test_helper"

class Api::ContributionsControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get "/api/contributions"

    assert_response :unauthorized
  end

  test "forbids a member who is not active" do
    user = create_user
    create_member(user: user, status: "suspended")

    sign_in_as(user)

    get "/api/contributions"

    assert_response :forbidden
  end

  test "returns only the authenticated member's contributions" do
    user = create_user
    member = create_member(user: user)

    other_user = create_user
    other_member = create_member(user: other_user)

    own_contribution = create_contribution(member: member)
    create_contribution(member: other_member)

    sign_in_as(user)

    get "/api/contributions"

    assert_response :success

    response_data = response.parsed_body
    contributions = response_data.fetch("contributions")

    assert_equal 1, contributions.length
    assert_equal own_contribution.id, contributions.first.fetch("id")
  end

  test "returns the due amount and outstanding balance for an unpaid contribution" do
    user = create_user
    member = create_member(user: user)

    create_contribution(
      member: member,
      amount_due: 2000
    )

    sign_in_as(user)

    get "/api/contributions"

    assert_response :success

    item = response.parsed_body.fetch("contributions").first

    assert_equal "2000.00", item.fetch("amount_due")
    assert_equal "0.00", item.fetch("amount_paid")
    assert_equal "2000.00", item.fetch("outstanding_balance")
  end

  private

  def create_user
    User.create!(
      email_address: "contribution-#{SecureRandom.hex(4)}@example.com",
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

  def create_contribution(member:, amount_due: 2000)
    MonthlyContribution.create!(
      member: member,
      contribution_month: Date.current.beginning_of_month,
      amount_due: amount_due
    )
  end
end
