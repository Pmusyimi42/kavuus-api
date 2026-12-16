
require "test_helper"

class MemberCreditDebitServiceTest < ActiveSupport::TestCase
  setup do
    user = User.create!(
      email_address: "credit-debit-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: user,
      full_name: "Credit Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )

    create_credit(3000)
  end

  test "successfully debits credit against a contribution" do
    contribution = create_contribution(2000)

    debit = MemberCreditDebitService.new(
      member: @member,
      monthly_contribution: contribution,
      amount: 500
    ).call

    assert_equal "debit", debit.transaction_type
    assert_equal 500, debit.amount
    assert_equal 2500, @member.available_credit
    assert_equal 1500, contribution.outstanding_balance
  end

  test "successfully debits credit against a fine" do
    contribution = create_contribution(2000)

    fine = Fine.create!(
      member: @member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.current
    )

    debit = MemberCreditDebitService.new(
      member: @member,
      fine: fine,
      amount: 50
    ).call

    assert_equal "debit", debit.transaction_type
    assert_equal fine, debit.fine
    assert_equal 50, debit.amount
    assert_equal 2950, @member.available_credit
    assert_equal 50, fine.outstanding_balance
  end

  test "rejects a debit greater than available credit" do
    contribution = create_contribution(4000)

    assert_raises(ActiveRecord::RecordInvalid) do
      MemberCreditDebitService.new(
        member: @member,
        monthly_contribution: contribution,
        amount: 3500
      ).call
    end

    assert_equal 3000, @member.available_credit
    assert_equal 0, contribution.amount_paid
  end

  test "allows repeated partial debits until the contribution is fully paid" do
    contribution = create_contribution(2000)

    first_debit = MemberCreditDebitService.new(
      member: @member,
      monthly_contribution: contribution,
      amount: 1200
    ).call

    second_debit = MemberCreditDebitService.new(
      member: @member,
      monthly_contribution: contribution,
      amount: 800
    ).call

    assert_equal 1200, first_debit.amount
    assert_equal 800, second_debit.amount
    assert_equal 0, contribution.outstanding_balance
    assert_equal 1000, @member.available_credit

    assert_raises(ActiveRecord::RecordInvalid) do
      MemberCreditDebitService.new(
        member: @member,
        monthly_contribution: contribution,
        amount: 1
      ).call
    end
  end

  test "rejects a debit greater than the outstanding contribution balance" do
    contribution = create_contribution(2000)

    assert_raises(ActiveRecord::RecordInvalid) do
      MemberCreditDebitService.new(
        member: @member,
        monthly_contribution: contribution,
        amount: 2500
      ).call
    end

    assert_equal 3000, @member.available_credit
    assert_equal 0, contribution.amount_paid
  end

  test "rejects a request without an obligation" do
    assert_raises(ArgumentError) do
      MemberCreditDebitService.new(
        member: @member,
        amount: 500
      ).call
    end
  end

  test "rejects a request with both obligation types" do
    contribution = create_contribution(2000)

    fine = Fine.create!(
      member: @member,
      monthly_contribution: contribution,
      amount: 100,
      assessed_on: Date.current
    )

    assert_raises(ArgumentError) do
      MemberCreditDebitService.new(
        member: @member,
        monthly_contribution: contribution,
        fine: fine,
        amount: 100
      ).call
    end
  end


  test "rejects an obligation belonging to another member" do
    other_user = User.create!(
      email_address: "other-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    other_member = Member.create!(
      user: other_user,
      full_name: "Other Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )

    other_contribution = MonthlyContribution.create!(
      member: other_member,
      contribution_month: Date.new(2027, 3, 1),
      amount_due: 2000
    )

    assert_raises(ActiveRecord::RecordInvalid) do
      MemberCreditDebitService.new(
        member: @member,
        monthly_contribution: other_contribution,
        amount: 500
      ).call
    end

    assert_equal 3000, @member.available_credit
    assert_equal 0, other_contribution.amount_paid
  end


  private

  def create_contribution(amount)
    MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: amount
    )
  end

  def create_credit(amount)
    payment = Payment.create!(
      member: @member,
      amount: amount,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: amount
    )

    payment.review!(
      actual_amount: amount,
      reviewer: @member
    )
  end
end
