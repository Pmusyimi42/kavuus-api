
require "test_helper"

class MembershipApplicationReviewServiceTest < ActiveSupport::TestCase
  setup do
    @chairperson = create_member
    @vice_chairperson = create_member
    @treasurer = create_member
    @secretary = create_member
    @ordinary_member = create_member

    appoint(@chairperson, "chairperson")
    appoint(@vice_chairperson, "vice_chairperson")
    appoint(@treasurer, "treasurer")
    appoint(@secretary, "secretary")

    @application = create_application
  end


  test "active Chairperson can approve a pending application" do
    service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "approved"
    )

    service.call

    assert_equal "approved", @application.reload.status
    assert_equal @chairperson, @application.reviewer
    assert_not_nil @application.reviewed_at
  end


  test "active Vice Chairperson can approve a pending application independently" do
    service = MembershipApplicationReviewService.new(
      actor: @vice_chairperson,
      application: @application,
      decision: "approved"
    )

    service.call

    assert_equal "approved", @application.reload.status
    assert_equal @vice_chairperson, @application.reviewer
    assert_not_nil @application.reviewed_at
  end


  test "active Vice Chairperson can reject a pending application independently" do
    service = MembershipApplicationReviewService.new(
      actor: @vice_chairperson,
      application: @application,
      decision: "rejected"
    )

    service.call

    assert_equal "rejected", @application.reload.status
    assert_equal @vice_chairperson, @application.reviewer
    assert_not_nil @application.reviewed_at
  end


  test "Treasurer cannot review membership applications" do
    service = MembershipApplicationReviewService.new(
      actor: @treasurer,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "Secretary cannot review membership applications" do
    service = MembershipApplicationReviewService.new(
      actor: @secretary,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "ordinary member cannot review membership applications" do
    service = MembershipApplicationReviewService.new(
      actor: @ordinary_member,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "suspended Chairperson cannot review membership applications" do
    @chairperson.update!(status: "suspended")

    service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "suspended Vice Chairperson cannot review membership applications" do
    @vice_chairperson.update!(status: "suspended")

    service = MembershipApplicationReviewService.new(
      actor: @vice_chairperson,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "active member with an ended Chairperson appointment cannot review applications" do
    appointment = @chairperson.leadership_appointments.find_by!(
      position: "chairperson"
    )
    appointment.update!(end_date: Date.current)

    service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "active", @chairperson.reload.status
    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "active member with an ended Vice Chairperson appointment cannot review applications" do
    appointment = @vice_chairperson.leadership_appointments.find_by!(
      position: "vice_chairperson"
    )
    appointment.update!(end_date: Date.current)

    service = MembershipApplicationReviewService.new(
      actor: @vice_chairperson,
      application: @application,
      decision: "approved"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "active", @vice_chairperson.reload.status
    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end


  test "cannot review an application that has already been reviewed" do
    first_service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "approved"
    )

    first_service.call

    second_service = MembershipApplicationReviewService.new(
      actor: @vice_chairperson,
      application: @application,
      decision: "rejected"
    )

    assert_raises(ActiveRecord::RecordInvalid) do
      second_service.call
    end

    assert_equal "approved", @application.reload.status
    assert_equal @chairperson, @application.reviewer
  end



  test "rejects an invalid review decision" do
    service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "pending"
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "pending", @application.reload.status
    assert_nil @application.reviewer
  end

  test "active Chairperson can reject a pending application" do
    service = MembershipApplicationReviewService.new(
      actor: @chairperson,
      application: @application,
      decision: "rejected"
    )

    service.call

    assert_equal "rejected", @application.reload.status
    assert_equal @chairperson, @application.reviewer
    assert_not_nil @application.reviewed_at
  end

  private

  def create_member(status: "active")
    user = User.create!(
      email_address: "reviewer-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )

    Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: status
    )
  end

  def appoint(member, position)
    LeadershipAppointment.create!(
      member: member,
      position: position
    )
  end

  def create_application
    MembershipApplication.create!(
      full_name: "New Applicant",
      phone_number: "0712345678",
      email_address: "applicant-#{SecureRandom.hex(4)}@example.com"
    )
  end
end
