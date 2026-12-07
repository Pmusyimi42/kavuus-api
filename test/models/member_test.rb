
require "test_helper"

class MemberTest < ActiveSupport::TestCase
  test "suspending a member automatically ends their active appointment" do
    member = create_member
    appointment = create_appointment(member)

    member.update!(status: "suspended")

    assert_equal Date.current, appointment.reload.end_date
  end

  test "exiting a member automatically ends their active appointment" do
    member = create_member
    appointment = create_appointment(member)

    member.update!(status: "exited")

    assert_equal Date.current, appointment.reload.end_date
  end

  test "reactivating a member does not reopen an old appointment" do
    member = create_member
    appointment = create_appointment(member)

    member.update!(status: "suspended")
    member.update!(status: "active")

    assert_equal Date.current, appointment.reload.end_date
  end

  test "changing other member details does not end an appointment" do
    member = create_member
    appointment = create_appointment(member)

    member.update!(full_name: "Updated Member Name")

    assert_nil appointment.reload.end_date
  end

  test "rolls back status change if appointment closure fails" do
    member = create_member
    appointment = create_appointment(member)

    appointment.update_column(:start_date, Date.current + 1.day)

    assert_raises(ActiveRecord::RecordInvalid) do
      member.update!(status: "suspended")
    end

    assert_equal "active", member.reload.status
    assert_nil appointment.reload.end_date
  end

  private

  def create_member
    user = User.create!(
      email_address: "member-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )
  end

  def create_appointment(member)
    LeadershipAppointment.create!(
      member: member,
      position: "treasurer"
    )
  end
end
