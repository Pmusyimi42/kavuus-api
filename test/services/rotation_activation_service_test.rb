
require "test_helper"

class RotationActivationServiceTest < ActiveSupport::TestCase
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

    @rotation_schedule = create_rotation_schedule
  end

  test "active Chairperson can activate a preparing rotation" do
    service = RotationActivationService.new(
      actor: @chairperson,
      rotation_schedule: @rotation_schedule
    )

    result = service.call

    assert_equal @rotation_schedule, result
    assert_equal "active", @rotation_schedule.reload.status
    assert_equal @chairperson, @rotation_schedule.started_by
    assert_not_nil @rotation_schedule.started_at
  end

  test "active Vice Chairperson can activate a preparing rotation independently" do
    service = RotationActivationService.new(
      actor: @vice_chairperson,
      rotation_schedule: @rotation_schedule
    )

    service.call

    assert_equal "active", @rotation_schedule.reload.status
    assert_equal @vice_chairperson, @rotation_schedule.started_by
    assert_not_nil @rotation_schedule.started_at
  end

  test "Treasurer cannot activate a rotation" do
    assert_activation_rejected(@treasurer)
  end

  test "Secretary cannot activate a rotation" do
    assert_activation_rejected(@secretary)
  end

  test "ordinary member cannot activate a rotation" do
    assert_activation_rejected(@ordinary_member)
  end

  test "suspended Chairperson cannot activate a rotation" do
    @chairperson.update!(status: "suspended")

    assert_activation_rejected(@chairperson)
  end

  test "suspended Vice Chairperson cannot activate a rotation" do
    @vice_chairperson.update!(status: "suspended")

    assert_activation_rejected(@vice_chairperson)
  end

  test "active member with an ended Chairperson appointment cannot activate a rotation" do
    appointment = @chairperson.leadership_appointments.find_by!(
      position: "chairperson"
    )
    appointment.update!(end_date: Date.current)

    assert_activation_rejected(@chairperson)
  end

  test "active member with an ended Vice Chairperson appointment cannot activate a rotation" do
    appointment = @vice_chairperson.leadership_appointments.find_by!(
      position: "vice_chairperson"
    )
    appointment.update!(end_date: Date.current)

    assert_activation_rejected(@vice_chairperson)
  end

  test "cannot activate a rotation that is already active" do
    @rotation_schedule.update!(
      status: "active",
      started_at: Time.current,
      started_by: @chairperson
    )

    service = RotationActivationService.new(
      actor: @vice_chairperson,
      rotation_schedule: @rotation_schedule
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "active", @rotation_schedule.reload.status
    assert_equal @chairperson, @rotation_schedule.started_by
  end

  test "cannot activate a completed rotation" do
    @rotation_schedule.update!(
      status: "active",
      started_at: Time.current,
      started_by: @chairperson
    )

    @rotation_schedule.update!(
      status: "completed",
      completed_at: Time.current,
      completed_by: @chairperson
    )

    service = RotationActivationService.new(
      actor: @vice_chairperson,
      rotation_schedule: @rotation_schedule
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "completed", @rotation_schedule.reload.status
  end

  test "cannot activate a cancelled rotation" do
    @rotation_schedule.update!(
      status: "cancelled",
      cancelled_at: Time.current,
      cancelled_by: @chairperson,
      cancellation_reason: "Test cancellation"
    )

    service = RotationActivationService.new(
      actor: @vice_chairperson,
      rotation_schedule: @rotation_schedule
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "cancelled", @rotation_schedule.reload.status
  end

  test "cannot activate another rotation while one is already active" do
    @rotation_schedule.update!(
      status: "active",
      started_at: Time.current,
      started_by: @chairperson
    )

    another_schedule = create_rotation_schedule

    service = RotationActivationService.new(
      actor: @vice_chairperson,
      rotation_schedule: another_schedule
    )

    assert_raises(ActiveRecord::RecordNotUnique) do
      service.call
    end

    assert_equal "preparing", another_schedule.reload.status
    assert_nil another_schedule.started_at
    assert_nil another_schedule.started_by
  end

  private

  def assert_activation_rejected(actor)
    service = RotationActivationService.new(
      actor: actor,
      rotation_schedule: @rotation_schedule
    )

    assert_raises(ArgumentError) do
      service.call
    end

    assert_equal "preparing", @rotation_schedule.reload.status
    assert_nil @rotation_schedule.started_at
    assert_nil @rotation_schedule.started_by
  end

  def create_member(status: "active")
    user = User.create!(
      email_address: "rotation-#{SecureRandom.hex(4)}@example.com",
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

  def create_rotation_schedule
    RotationSchedule.create!(
      dispatch_amount: 80_000
    )
  end
end
