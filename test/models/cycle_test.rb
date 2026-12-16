require "test_helper"

class CycleTest < ActiveSupport::TestCase
  test "accepts the first contribution cycle" do
    cycle = build_cycle

    assert_predicate cycle, :valid?
  end

  test "accepts a later contribution cycle" do
    cycle = build_cycle(cycle_number: 3)

    assert_predicate cycle, :valid?

    assert_equal Date.new(2026, 9, 6), cycle.contribution_starts_on
    assert_equal Date.new(2027, 1, 5), cycle.contribution_ends_on
    assert_equal Date.new(2027, 1, 6), cycle.dispatch_due_on
  end

  test "rejects an incorrect contribution start date" do
    cycle = build_cycle(
      contribution_starts_on: Date.new(2026, 1, 7)
    )

    assert_not cycle.valid?

    assert_includes(
      cycle.errors[:contribution_starts_on],
      "does not match the official cycle schedule"
    )
  end

  test "rejects an incorrect contribution end date" do
    cycle = build_cycle(
      contribution_ends_on: Date.new(2026, 5, 4)
    )

    assert_not cycle.valid?

    assert_includes(
      cycle.errors[:contribution_ends_on],
      "does not match the official cycle schedule"
    )
  end

  test "rejects an incorrect dispatch date" do
    cycle = build_cycle(
      dispatch_due_on: Date.new(2026, 5, 7)
    )

    assert_not cycle.valid?

    assert_includes(
      cycle.errors[:dispatch_due_on],
      "does not match the official dispatch schedule"
    )
  end

  test "rejects a zero cycle number" do
    cycle = build_cycle(cycle_number: 0)

    assert_not cycle.valid?
    assert cycle.errors[:cycle_number].any?
  end

  test "rejects missing required dates" do
    cycle = Cycle.new(cycle_number: 1)

    assert_not cycle.valid?

    assert cycle.errors[:contribution_starts_on].any?
    assert cycle.errors[:contribution_ends_on].any?
    assert cycle.errors[:dispatch_due_on].any?
  end

  test "rejects duplicate cycle numbers" do
    build_cycle.save!

    duplicate = build_cycle

    assert_not duplicate.valid?
    assert_includes(
      duplicate.errors[:cycle_number],
      "has already been taken"
    )
  end

  test "rejects duplicate dispatch dates" do
    build_cycle.save!

    duplicate = build_cycle(
      cycle_number: 2,
      dispatch_due_on: Date.new(2026, 5, 6)
    )

    assert_not duplicate.valid?
    assert_includes(
      duplicate.errors[:dispatch_due_on],
      "has already been taken"
    )
  end

  test "database rejects a dispatch date outside the official schedule" do
    assert_raises(ActiveRecord::StatementInvalid) do
      Cycle.insert_all!([
        {
          cycle_number: 4,
          contribution_starts_on: Date.new(2027, 1, 7),
          contribution_ends_on: Date.new(2027, 5, 6),
          dispatch_due_on: Date.new(2027, 5, 7)
        }
      ])
    end
  end

  private

  def build_cycle(cycle_number: 1, **overrides)
    dispatch_date = Cycle::FIRST_DISPATCH_DATE.advance(
      months: (cycle_number - 1) * Cycle::CYCLE_DURATION_MONTHS
    )

    attributes = {
      cycle_number: cycle_number,
      contribution_starts_on: dispatch_date.advance(months: -4),
      contribution_ends_on: dispatch_date - 1.day,
      dispatch_due_on: dispatch_date
    }

    Cycle.new(attributes.merge(overrides))
  end
end
