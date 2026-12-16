require "test_helper"

class Api::CreditsControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get "/api/credit"

    assert_response :unauthorized
  end

  test "forbids a member who is not active" do
    user = create_user
    create_member(user: user, status: "suspended")

    sign_in_as(user)

    get "/api/credit"

    assert_response :forbidden
  end

  test "returns only the authenticated member's credit transactions" do
    user = create_user
    member = create_member(user: user)

    other_member = create_member(user: create_user)

    create_credit(member: member, amount: 300)
    create_credit(member: other_member, amount: 500)

    sign_in_as(user)

    get "/api/credit"

    assert_response :success

    response_data = response.parsed_body

    assert_equal "300.00", response_data.fetch("available_credit")

    transactions = response_data.fetch("transactions")

    assert_equal 1, transactions.length
    assert_equal "credit", transactions.first.fetch("transaction_type")
    assert_equal "300.00", transactions.first.fetch("amount")
  end

  test "returns available credit and transaction history for contributions and fines" do
    user = create_user
    member = create_member(user: user)

    payment = create_credit(
      member: member,
      amount: 1000,
      payment_date: Date.new(2026, 12, 10)
    )

    contribution = MonthlyContribution.create!(
      member: member,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 2000
    )

    fine = Fine.create!(
      member: member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.new(2026, 12, 6)
    )

    fine_debit = MemberCreditDebitService.new(
      member: member,
      fine: fine,
      amount: 50,
      transaction_date: Date.new(2026, 12, 13)
    ).call

    contribution_debit = MemberCreditDebitService.new(
      member: member,
      monthly_contribution: contribution,
      amount: 300,
      transaction_date: Date.new(2026, 12, 12)
    ).call

    sign_in_as(user)

    get "/api/credit"

    assert_response :success

    response_data = response.parsed_body

    assert_equal "650.00", response_data.fetch("available_credit")

    transactions = response_data.fetch("transactions")

    assert_equal 3, transactions.length

    assert_equal [
      fine_debit.id,
      contribution_debit.id,
      MemberCreditTransaction.find_by!(
        payment: payment,
        transaction_type: "credit"
      ).id
    ], transactions.map { |transaction| transaction.fetch("id") }

    transactions_by_id = transactions.index_by do |transaction|
      transaction.fetch("id")
    end

    fine_item = transactions_by_id.fetch(fine_debit.id)

    assert_equal "debit", fine_item.fetch("transaction_type")
    assert_equal "50.00", fine_item.fetch("amount")
    assert_equal fine.id, fine_item.fetch("fine_id")
    assert_equal "2026-12-06", fine_item.fetch("assessed_on")

    contribution_item = transactions_by_id.fetch(contribution_debit.id)

    assert_equal "debit", contribution_item.fetch("transaction_type")
    assert_equal "300.00", contribution_item.fetch("amount")
    assert_equal contribution.id,
                 contribution_item.fetch("monthly_contribution_id")
    assert_equal "2026-12-01",
                 contribution_item.fetch("contribution_month")

    credit_item = transactions_by_id.fetch(
      MemberCreditTransaction.find_by!(
        payment: payment,
        transaction_type: "credit"
      ).id
    )

    assert_equal "credit", credit_item.fetch("transaction_type")
    assert_equal "1000.00", credit_item.fetch("amount")
    assert_equal payment.id, credit_item.fetch("payment_id")
  end

  private

  def create_user
    User.create!(
      email_address: "credit-api-#{SecureRandom.hex(4)}@example.com",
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

  def create_credit(member:, amount:, payment_date: Date.current)
    payment = Payment.create!(
      member: member,
      amount: amount,
      payment_date: payment_date,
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
