require "test_helper"

class FineAssessmentServiceTest < ActiveSupport::TestCase
  setup do
    user = User.create!(
      email_address: "fine-service-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.new(2026, 11, 1),
      status: "active"
    )
  end

  test "does not assess fines before the 6th" do
    create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 5)
    )

    assert_equal 0, service.call
    assert_equal 0, Fine.count
  end

  test "creates a fine for an unpaid contribution" do
    create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 1, service.call
    assert_equal 1, Fine.count
    assert_equal 100, Fine.first.amount
  end

  test "does not create a fine for a fully paid contribution" do
    contribution = create_contribution(Date.new(2026, 12, 1))

    record_verified_payment(
      contribution,
      amount: 2100,
      payment_date: Date.new(2026, 12, 5)
    )

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 0, service.call
    assert_equal 0, Fine.count
  end

  test "creates a fine when only part of the contribution was paid" do
    contribution = create_contribution(Date.new(2026, 12, 1))

    record_verified_payment(
      contribution,
      amount: 1000,
      payment_date: Date.new(2026, 12, 5)
    )

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 1, service.call
    assert_equal 100, Fine.first.amount
  end

  test "does not count payments made after the cutoff date" do
    contribution = create_contribution(Date.new(2026, 12, 1))

    record_verified_payment(
      contribution,
      amount: 2100,
      payment_date: Date.new(2026, 12, 6)
    )

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 1, service.call
    assert_equal 100, Fine.first.amount
  end

  test "does not create duplicate fines when run twice" do
    create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    service.call
    service.call

    assert_equal 1, Fine.count
  end

  test "creates another fine on a later assessment date" do
    contribution = create_contribution(Date.new(2026, 11, 1))

    november_service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 11, 6)
    )

    december_service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    november_service.call
    december_service.call

    assert_equal 2, Fine.where(monthly_contribution: contribution).count
  end
    test "does not assess another fine after the contribution is cleared" do
      contribution = create_contribution(Date.new(2026, 11, 1))

      november_service = FineAssessmentService.new(
        assessment_date: Date.new(2026, 11, 6)
      )

      november_service.call

      record_verified_payment(
        contribution,
        amount: 2100,
        payment_date: Date.new(2026, 11, 20)
      )

      december_service = FineAssessmentService.new(
        assessment_date: Date.new(2026, 12, 6)
      )

      december_service.call

      assert_equal 1, Fine.where(monthly_contribution: contribution).count
    end


  test "assesses a fine when a member joins on the 5th" do
    @member.update!(date_joined: Date.new(2026, 12, 5))
    contribution = create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 1, service.call
    assert_equal 100, Fine.find_by!(monthly_contribution: contribution).amount
  end

  test "does not assess a fine when a member joins on the 6th" do
    @member.update!(date_joined: Date.new(2026, 12, 6))
    create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 0, service.call
    assert_equal 0, Fine.count
  end

  test "does not assess a fine when a member joins after the 6th" do
    @member.update!(date_joined: Date.new(2026, 12, 10))
    create_contribution(Date.new(2026, 12, 1))

    service = FineAssessmentService.new(
      assessment_date: Date.new(2026, 12, 6)
    )

    assert_equal 0, service.call
    assert_equal 0, Fine.count
  end


  private

  def create_contribution(month)
    MonthlyContribution.create!(
      member: @member,
      contribution_month: month
    )
  end

  def record_verified_payment(contribution, amount:, payment_date:)
    payment = Payment.create!(
      member: @member,
      amount: amount,
      payment_date: payment_date,
      payment_method: "mpesa"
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
