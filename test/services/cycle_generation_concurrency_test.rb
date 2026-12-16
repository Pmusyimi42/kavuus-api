
require "test_helper"

class CycleGenerationConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    assert_empty Cycle.all, "Expected an empty cycles table before concurrency test"
  end

  teardown do
    Cycle.where(cycle_number: [ 1, 2 ]).delete_all
  end

  test "concurrent calls create successive cycles without duplicates" do
    ready = Queue.new
    start = Queue.new
    results = Queue.new

    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          begin
            result = CycleGenerationService.new.call
            results << result
          rescue StandardError => error
            results << error
          end
        end
      end
    end

    # Wait until both threads are ready.
    2.times { ready.pop }

    # Release both threads to call the service.
    2.times { start << true }

    threads.each(&:join)

    outcomes = 2.times.map { results.pop }

    errors = outcomes.select { |outcome| outcome.is_a?(Exception) }
    raise errors.first unless errors.empty?

    assert_equal 2, outcomes.count(:created)

    cycles = Cycle.order(:cycle_number)

    assert_equal 2, cycles.count
    assert_equal [ 1, 2 ], cycles.pluck(:cycle_number)

    assert_equal(
      [ Date.new(2026, 5, 6), Date.new(2026, 9, 6) ],
      cycles.pluck(:dispatch_due_on)
    )
  ensure
    threads&.each(&:join)
  end
end
