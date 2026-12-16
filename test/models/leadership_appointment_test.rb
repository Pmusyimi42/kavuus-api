require "test_helper"

class LeadershipAppointmentTest < ActiveSupport::TestCase
  test "creates an appointment for an active member" do
    member = create_member

    appointment = LeadershipAppointment.new(
      member: member,
      position: "chairperson"
    )

    assert appointment.save
    assert_equal Date.current, appointment.start_date
    assert_nil appointment.end_date
  end

  test "does not allow a suspended member to receive an appointment" do
    member = create_member(status: "suspended")

    appointment = LeadershipAppointment.new(
      member: member,
      position: "chairperson"
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:member],
      "must be an active member to receive an appointment"
  end

  test "does not allow an exited member to receive an appointment" do
    member = create_member(status: "exited")

    appointment = LeadershipAppointment.new(
      member: member,
      position: "chairperson"
    )

    assert_not appointment.valid?
  end

  test "does not allow two members to hold the same active position" do
    first_member = create_member
    second_member = create_member(user: users(:two))

    LeadershipAppointment.create!(
      member: first_member,
      position: "chairperson"
    )

    appointment = LeadershipAppointment.new(
      member: second_member,
      position: "chairperson"
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:position], "has already been taken"
  end

  test "does not allow one member to hold two active positions" do
    member = create_member

    LeadershipAppointment.create!(
      member: member,
      position: "chairperson"
    )

    appointment = LeadershipAppointment.new(
      member: member,
      position: "treasurer"
    )

    assert_not appointment.valid?
    assert_includes appointment.errors[:member_id], "has already been taken"
  end

  test "does not allow appointment details to be changed" do
    member = create_member

    appointment = LeadershipAppointment.create!(
      member: member,
      position: "chairperson"
    )

    appointment.position = "treasurer"
    appointment.start_date = Date.current - 1

    assert_not appointment.valid?
    assert_includes appointment.errors[:position],
      "cannot be changed after appointment creation"
    assert_includes appointment.errors[:start_date],
      "cannot be changed after appointment creation"
  end

  test "allows an appointment to be ended" do
    member = create_member

    appointment = LeadershipAppointment.create!(
      member: member,
      position: "chairperson"
    )

    end_date = Date.current + 30.days

    assert appointment.update(end_date: end_date)
    assert_equal end_date, appointment.reload.end_date
  end

  test "does not allow an ended appointment to be reopened" do
    member = create_member

    appointment = LeadershipAppointment.create!(
      member: member,
      position: "chairperson"
    )

    appointment.update!(end_date: Date.current + 30.days)

    appointment.end_date = nil

    assert_not appointment.valid?
    assert_includes appointment.errors[:end_date],
      "cannot be changed after the appointment has ended"
  end

  test "does not allow an end date before the start date" do
    member = create_member

    appointment = LeadershipAppointment.create!(
      member: member,
      position: "chairperson"
    )

    appointment.end_date = appointment.start_date - 1.day

    assert_not appointment.valid?
    assert_includes appointment.errors[:end_date],
      "cannot be before the appointment start date"
  end

  test "does not allow the appointed member to be changed" do
    first_member = create_member
    second_member = create_member(user: users(:two))

    appointment = LeadershipAppointment.create!(
      member: first_member,
      position: "chairperson"
    )

    appointment.member = second_member

    assert_not appointment.valid?
    assert_includes appointment.errors[:member_id],
      "cannot be changed after appointment creation"
  end

  private

  def create_member(user: users(:one), status: "active")
    member = user.member || Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: status
    )

    member.update!(status: status) unless member.status == status

    member
  end
end
