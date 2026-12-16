require "test_helper"

class MemberCreditTransactionTest < ActiveSupport::TestCase
  setup do
    @payer = create_member("Payer")
    @recipient = create_member("Recipient")
    @outsider = create_member("Outsider")

    @payment = Payment.create!(
      member: @payer,
      amount: 3000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )

    PaymentDistribution.create!(
      payment: @payment,
      member: @recipient,
      amount: 3000
    )

    @payment.review!(
      actual_amount: 3000,
      reviewer: @payer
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

  test "credit can belong to a recipient other than the payer" do
    credit = MemberCreditTransaction.find_by!(
      payment: @payment,
      transaction_type: "credit"
    )

    assert_equal @recipient, credit.member
    assert_not_equal @payer, credit.member
  end

  test "credit cannot belong to a member absent from payment distributions" do
    credit = MemberCreditTransaction.new(
      member: @outsider,
      payment: @payment,
      transaction_type: "credit",
      amount: 500,
      transaction_date: Date.current
    )

    assert_not credit.valid?
    assert_includes credit.errors[:member],
                    "must be a recipient in the payment distributions"
  end

  test "calculates available credit from the ledger" do
    assert_equal 3000, @recipient.available_credit
  end

  test "allows a debit within the available credit" do
    contribution = MonthlyContribution.create!(
      member: @recipient,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 2000
    )

    debit = MemberCreditTransaction.new(
      member: @recipient,
      monthly_contribution: contribution,
      transaction_type: "debit",
      amount: 500,
      transaction_date: Date.current
    )

    assert debit.valid?
  end

  test "rejects a debit greater than available credit" do
    contribution = MonthlyContribution.create!(
      member: @recipient,
      contribution_month: Date.new(2026, 12, 1),
      amount_due: 4000
    )

    debit = MemberCreditTransaction.new(
      member: @recipient,
      monthly_contribution: contribution,
      transaction_type: "debit",
      amount: 3500,
      transaction_date: Date.current
    )

    assert_not debit.valid?
    assert_includes debit.errors[:amount],
                    "exceeds the member's available credit"
  end


  test "rejects a debit greater than the outstanding contribution balance" do
    contribution = MonthlyContribution.create!(
      member: @recipient,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: 2000
    )

    debit = MemberCreditTransaction.new(
      member: @recipient,
      monthly_contribution: contribution,
      transaction_type: "debit",
      amount: 2500,
      transaction_date: Date.current
    )

    assert_not debit.valid?
    assert_includes debit.errors[:amount],
                "exceeds the outstanding obligation balance"
  end


  test "rejects a credit debit that exceeds the balance after ordinary payments" do
    contribution = MonthlyContribution.create!(
      member: @recipient,
      contribution_month: Date.new(2027, 2, 1),
      amount_due: 2000
    )

    PaymentAllocation.create!(
      payment: @payment,
      payment_distribution: @payment.payment_distributions.find_by!(
        member: @recipient
      ),
      allocatable: contribution,
      amount: 1500
    )

    debit = MemberCreditTransaction.new(
      member: @recipient,
      monthly_contribution: contribution,
      transaction_type: "debit",
      amount: 501,
      transaction_date: Date.current
    )

    assert_not debit.valid?
    assert_includes debit.errors[:amount],
                    "exceeds the outstanding obligation balance"
  end

  test "persisted credit transactions cannot be updated or deleted" do
    credit = MemberCreditTransaction.find_by!(
      payment: @payment,
      member: @recipient,
      transaction_type: "credit"
    )

    assert_not credit.update(amount: 2500)
    assert_not credit.destroy

    credit.reload
    assert_equal 3000, credit.amount
  end

  test "credit cannot exceed the payment distribution amount" do
    credit = MemberCreditTransaction.find_by!(
      payment: @payment,
      member: @recipient,
      transaction_type: "credit"
    )

    credit.assign_attributes(amount: 3001)

    assert_not credit.valid?

    assert_includes credit.errors[:amount],
                    "exceeds the payment distribution amount"
  end
end
