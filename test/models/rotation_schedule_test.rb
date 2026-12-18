require "test_helper"

class RotationScheduleTest < ActiveSupport::TestCase
  test "accepts a preparing rotation with a positive dispatch amount" do
    rotation = build_rotation_schedule

    assert_predicate rotation, :valid?
    assert_equal "preparing", rotation.status
  end

  test "rejects a zero dispatch amount" do
    rotation = build_rotation_schedule(dispatch_amount: 0)

    assert_not rotation.valid?
    assert rotation.errors[:dispatch_amount].any?
  end

  test "rejects a negative dispatch amount" do
    rotation = build_rotation_schedule(dispatch_amount: -1)

    assert_not rotation.valid?
    assert rotation.errors[:dispatch_amount].any?
  end

  test "rejects an invalid status" do
    rotation = build_rotation_schedule(status: "pending")

    assert_not rotation.valid?
    assert_includes rotation.errors[:status], "is not included in the list"
  end

  test "rejects an active rotation without activation details" do
    rotation = build_rotation_schedule(status: "active")

    assert_not rotation.valid?
    assert rotation.errors[:started_at].any?
    assert rotation.errors[:started_by].any?
  end

  test "accepts an active rotation with activation details" do
    rotation = build_rotation_schedule(
      status: "active",
      started_at: Time.current,
      started_by: members(:one)
    )

    assert_predicate rotation, :valid?
  end

  test "rejects a completed rotation without completion details" do
    rotation = build_rotation_schedule(
      status: "completed",
      started_at: Time.current,
      started_by: members(:one)
    )

    assert_not rotation.valid?
    assert rotation.errors[:completed_at].any?
    assert rotation.errors[:completed_by].any?
  end

  test "accepts a completed rotation with all lifecycle details" do
    rotation = build_rotation_schedule(
      status: "completed",
      started_at: 4.months.ago,
      started_by: members(:one),
      completed_at: Time.current,
      completed_by: members(:two)
    )

    assert_predicate rotation, :valid?
  end

  test "rejects a cancelled rotation without cancellation details" do
    rotation = build_rotation_schedule(status: "cancelled")

    assert_not rotation.valid?
    assert rotation.errors[:cancelled_at].any?
    assert rotation.errors[:cancelled_by].any?
    assert rotation.errors[:cancellation_reason].any?
  end

  test "accepts a cancelled rotation with cancellation details" do
    rotation = build_rotation_schedule(
      status: "cancelled",
      cancelled_at: Time.current,
      cancelled_by: members(:one),
      cancellation_reason: "Insufficient participation"
    )

    assert_predicate rotation, :valid?
  end

  test "database rejects a zero dispatch amount" do
    assert_raises(ActiveRecord::StatementInvalid) do
      RotationSchedule.insert_all!([
        {
          dispatch_amount: 0,
          status: "preparing",
          created_at: Time.current,
          updated_at: Time.current
        }
      ])
    end
  end

  test "database allows only one active rotation" do
    now = Time.current

    attributes = {
      dispatch_amount: 80_000,
      status: "active",
      started_at: now,
      started_by_id: members(:one).id,
      created_at: now,
      updated_at: now
    }

    RotationSchedule.insert_all!([ attributes ])

    assert_raises(ActiveRecord::RecordNotUnique) do
      RotationSchedule.insert_all!([ attributes ])
    end
  end

  test "database allows only one preparing rotation" do
    attributes = {
      dispatch_amount: 80_000,
      status: "preparing",
      created_at: Time.current,
      updated_at: Time.current
    }

    RotationSchedule.insert_all!([ attributes ])

    assert_raises(ActiveRecord::RecordNotUnique) do
      RotationSchedule.insert_all!([ attributes ])
    end
  end

  test "database rejects an active rotation without activation details" do
    now = Time.current

    assert_raises(ActiveRecord::StatementInvalid) do
      RotationSchedule.insert_all!([
        {
          dispatch_amount: 80_000,
          status: "active",
          created_at: now,
          updated_at: now
        }
      ])
    end
  end

  test "database rejects a completed rotation without completion details" do
    now = Time.current

    assert_raises(ActiveRecord::StatementInvalid) do
      RotationSchedule.insert_all!([
        {
          dispatch_amount: 80_000,
          status: "completed",
          started_at: now,
          started_by_id: members(:one).id,
          created_at: now,
          updated_at: now
        }
      ])
    end
  end

  test "database rejects a cancelled rotation without cancellation details" do
    now = Time.current

    assert_raises(ActiveRecord::StatementInvalid) do
      RotationSchedule.insert_all!([
        {
          dispatch_amount: 80_000,
          status: "cancelled",
          created_at: now,
          updated_at: now
        }
      ])
    end
  end

  test "rejects direct transition from preparing to completed" do
    rotation = build_rotation_schedule
    assert rotation.save

    rotation.status = "completed"
    rotation.started_at = Time.current
    rotation.started_by = members(:one)
    rotation.completed_at = Time.current
    rotation.completed_by = members(:two)

    assert_not rotation.valid?
    assert rotation.errors[:status].any?
  end

  test "allows transition from preparing to active" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "active",
      started_at: Time.current,
      started_by: members(:one)
    )

    assert_equal "active", rotation.reload.status
    assert_empty rotation.errors[:status]
  end

  test "allows transition from preparing to cancelled" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "cancelled",
      cancelled_at: Time.current,
      cancelled_by: members(:one),
      cancellation_reason: "Insufficient participation"
    )

    assert_equal "cancelled", rotation.reload.status
    assert_empty rotation.errors[:status]
  end

  test "allows transition from active to completed" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "active",
      started_at: 4.months.ago,
      started_by: members(:one)
    )

    assert_equal "active", rotation.reload.status

    assert rotation.update(
      status: "completed",
      completed_at: Time.current,
      completed_by: members(:two)
    )

    assert_equal "completed", rotation.reload.status
    assert_empty rotation.errors[:status]
  end

  test "rejects transition from active to cancelled" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "active",
      started_at: Time.current,
      started_by: members(:one)
    )

    rotation.status = "cancelled"
    rotation.started_at = nil
    rotation.started_by = nil
    rotation.cancelled_at = Time.current
    rotation.cancelled_by = members(:two)
    rotation.cancellation_reason = "Unexpected circumstances"

    assert_not rotation.valid?
    assert rotation.errors[:status].any?
  end

  test "rejects transition from completed to active" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "active",
      started_at: 4.months.ago,
      started_by: members(:one)
    )

    assert rotation.update(
      status: "completed",
      completed_at: Time.current,
      completed_by: members(:two)
    )

    rotation.status = "active"
    rotation.completed_at = nil
    rotation.completed_by = nil

    assert_not rotation.valid?
    assert rotation.errors[:status].any?
  end

  test "rejects transition from cancelled to preparing" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "cancelled",
      cancelled_at: Time.current,
      cancelled_by: members(:one),
      cancellation_reason: "Insufficient participation"
    )

    rotation.status = "preparing"
    rotation.cancelled_at = nil
    rotation.cancelled_by = nil
    rotation.cancellation_reason = nil

    assert_not rotation.valid?
    assert rotation.errors[:status].any?
  end

  test "rejects changing dispatch amount after activation" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(
      status: "active",
      started_at: Time.current,
      started_by: members(:one)
    )

    assert_not rotation.update(dispatch_amount: 90_000)
    assert rotation.errors[:dispatch_amount].any?
  end

  test "rejects changing dispatch amount while activating" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert_not rotation.update(
      status: "active",
      dispatch_amount: 90_000,
      started_at: Time.current,
      started_by: members(:one)
    )

    assert rotation.errors[:dispatch_amount].any?
  end

  test "allows changing dispatch amount while preparing" do
    rotation = build_rotation_schedule
    assert rotation.save

    assert rotation.update(dispatch_amount: 90_000)

    assert_equal 90_000, rotation.reload.dispatch_amount
    assert_empty rotation.errors
  end

  private

  def build_rotation_schedule(**overrides)
    attributes = {
      dispatch_amount: 80_000,
      status: "preparing"
    }

    RotationSchedule.new(attributes.merge(overrides))
  end
end
