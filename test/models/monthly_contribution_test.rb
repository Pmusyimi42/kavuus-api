require "test_helper"

class MonthlyContributionTest < ActiveSupport::TestCase
  setup do
    user = User.create!(
      email_address: "member-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: "active"
    )
  end

  test "valid monthly contribution" do
    contribution = MonthlyContribution.new(
      member: @member,
      contribution_month: Date.new(2026, 11, 1),
      amount_due: 2000
    )

    assert contribution.valid?
  end

  test "amount due defaults to 2000" do
    contribution = MonthlyContribution.new(
      member: @member,
      contribution_month: Date.new(2026, 11, 1)
    )

    assert_equal 2000, contribution.amount_due
  end

  test "cannot have two contributions for the same member and month" do
    MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 11, 1)
    )

    duplicate = MonthlyContribution.new(
      member: @member,
      contribution_month: Date.new(2026, 11, 1)
    )

    assert_not duplicate.valid?
  end

  test "different members can have contributions for the same month" do
    another_user = User.create!(
      email_address: "another-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    another_member = Member.create!(
      user: another_user,
      full_name: "Another Member",
      phone_number: "0712345679",
      date_joined: Date.current,
      status: "active"
    )

    MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 11, 1)
    )

    contribution = MonthlyContribution.new(
      member: another_member,
      contribution_month: Date.new(2026, 11, 1)
    )

    assert contribution.valid?
  end

  test "contribution month must be the first day of the month" do
    contribution = MonthlyContribution.new(
      member: @member,
      contribution_month: Date.new(2026, 11, 15)
    )

    assert_not contribution.valid?
  end

  test "amount due must be greater than zero" do
    contribution = MonthlyContribution.new(
      member: @member,
      contribution_month: Date.new(2026, 11, 1),
      amount_due: 0
    )

    assert_not contribution.valid?
  end

  test "counts verified payments made before the deadline" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 12, 1)
    )

    payment = Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.new(2026, 12, 4),
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: 2000
    )

    payment.review!(
      actual_amount: 2000,
      reviewer: @member
    )

    assert_equal 2000, contribution.amount_paid_by(Date.new(2026, 12, 5))
  end

  test "does not count payments made after the deadline" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 12, 1)
    )

    payment = Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.new(2026, 12, 6),
      payment_method: "mpesa"
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: 2000
    )

    payment.review!(
      actual_amount: 2000,
      reviewer: @member
    )

    assert_equal 0, contribution.amount_paid_by(Date.new(2026, 12, 5))
  end

  test "does not count pending payments" do
    contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 12, 1)
    )

    Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.new(2026, 12, 4),
      payment_method: "mpesa"
    )

    assert_equal 0, contribution.amount_paid_by(Date.new(2026, 12, 5))
  end
end
