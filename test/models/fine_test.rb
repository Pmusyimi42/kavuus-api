require "test_helper"

class FineTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(
      email_address: "fine-test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: @user,
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.current
    )

    @contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2026, 11, 1)
    )
  end

  test "valid fine can be created" do
    fine = Fine.new(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 11, 6)
    )

    assert fine.valid?
  end

  test "fine amount must be greater than zero" do
    fine = Fine.new(
      member: @member,
      monthly_contribution: @contribution,
      amount: 0,
      assessed_on: Date.new(2026, 11, 6)
    )

    assert_not fine.valid?
  end

  test "fine must have an assessment date" do
    fine = Fine.new(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100
    )

    assert_not fine.valid?
  end

  test "same contribution cannot receive two fines on the same date" do
    Fine.create!(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 11, 6)
    )

    duplicate_fine = Fine.new(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 11, 6)
    )

    assert_not duplicate_fine.valid?
  end

  test "fine must belong to the member who owns the contribution" do
    another_user = User.create!(
      email_address: "another-fine-test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    another_member = Member.create!(
      user: another_user,
      full_name: "Another Member",
      phone_number: "0798765432",
      date_joined: Date.current
    )

    fine = Fine.new(
      member: another_member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 11, 6)
    )

    assert_not fine.valid?
  end

  test "same contribution can receive fines on different assessment dates" do
    Fine.create!(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 11, 6)
    )

    another_fine = Fine.new(
      member: @member,
      monthly_contribution: @contribution,
      amount: 100,
      assessed_on: Date.new(2026, 12, 6)
    )

    assert another_fine.valid?
  end
end
