
require "test_helper"

class CycleGenerationServiceTest < ActiveSupport::TestCase
  test "creates the first cycle when no cycles exist" do
    result = CycleGenerationService.new.call

    cycle = Cycle.find_by(cycle_number: 1)

    assert_equal :created, result
    assert_not_nil cycle
    assert_equal Date.new(2026, 1, 6), cycle.contribution_starts_on
    assert_equal Date.new(2026, 5, 5), cycle.contribution_ends_on
    assert_equal Date.new(2026, 5, 6), cycle.dispatch_due_on
  end

  test "creates the next cycle after the latest existing cycle" do
    create_cycle(1)
    create_cycle(2)
    create_cycle(3)

    result = CycleGenerationService.new.call

    cycle = Cycle.find_by(cycle_number: 4)

    assert_equal :created, result
    assert_not_nil cycle
    assert_equal Date.new(2027, 1, 6), cycle.contribution_starts_on
    assert_equal Date.new(2027, 5, 5), cycle.contribution_ends_on
    assert_equal Date.new(2027, 5, 6), cycle.dispatch_due_on
  end

  test "creates successive cycles when called repeatedly" do
    create_cycle(1)

    service = CycleGenerationService.new

    first_result = service.call
    second_result = service.call

    assert_equal :created, first_result
    assert_equal :created, second_result
    assert_equal 3, Cycle.count
  end

  test "creates the next cycle after cycle two" do
    create_cycle(1)
    create_cycle(2)

    result = CycleGenerationService.new.call

    assert_equal :created, result
    assert_equal 3, Cycle.count
  end

  private

  def create_cycle(number)
    dispatch_date =
      Cycle::FIRST_DISPATCH_DATE.advance(
        months: (number - 1) * Cycle::CYCLE_DURATION_MONTHS
      )

    Cycle.create!(
      cycle_number: number,
      contribution_starts_on: dispatch_date.advance(months: -4),
      contribution_ends_on: dispatch_date - 1.day,
      dispatch_due_on: dispatch_date
    )
  end
end
