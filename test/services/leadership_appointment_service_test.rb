
require "test_helper"

class LeadershipAppointmentServiceTest < ActiveSupport::TestCase
  setup do
    @chairperson = create_member
    @member = create_member
    @another_member = create_member

    LeadershipAppointment.create!(
      member: @chairperson,
      position: "chairperson"
    )
  end

  test "appoints an active member to a vacant position" do
    appointment = LeadershipAppointmentService.new(
      actor: @chairperson,
      member: @member,
      position: "treasurer"
    ).call

    assert_equal @member, appointment.member
    assert_equal "treasurer", appointment.position
    assert_nil appointment.end_date
  end

  test "replaces the current holder of a position" do
    old_appointment = LeadershipAppointment.create!(
      member: @member,
      position: "treasurer"
    )

    new_appointment = LeadershipAppointmentService.new(
      actor: @chairperson,
      member: @another_member,
      position: "treasurer"
    ).call

    assert_equal Date.current, old_appointment.reload.end_date
    assert_equal @another_member, new_appointment.member
    assert_nil new_appointment.end_date
  end

  test "rejects a non-chairperson attempting to appoint a leader" do
    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @member,
        member: @another_member,
        position: "treasurer"
      ).call
    end
  end

  test "rejects an inactive chairperson" do
    @chairperson.update!(status: "suspended")

    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @chairperson,
        member: @member,
        position: "treasurer"
      ).call
    end
  end

  test "rejects an inactive proposed appointee" do
    @member.update!(status: "suspended")

    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @chairperson,
        member: @member,
        position: "treasurer"
      ).call
    end
  end

  test "rejects a member who already holds another position" do
    LeadershipAppointment.create!(
      member: @member,
      position: "secretary"
    )

    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @chairperson,
        member: @member,
        position: "treasurer"
      ).call
    end
  end

  test "rejects an invalid leadership position" do
    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @chairperson,
        member: @member,
        position: "ordinary_member"
      ).call
    end
  end

  test "does not end the existing appointment when replacement fails" do
    old_appointment = LeadershipAppointment.create!(
      member: @member,
      position: "treasurer"
    )

    assert_raises(ArgumentError) do
      LeadershipAppointmentService.new(
        actor: @chairperson,
        member: @member,
        position: "treasurer"
      ).call
    end

    assert_nil old_appointment.reload.end_date
  end

  private

  def create_member(status: "active")
    user = User.create!(
      email_address: "leader-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    Member.create!(
      user: user,
      full_name: "Test Leader",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: status
    )
  end
end
