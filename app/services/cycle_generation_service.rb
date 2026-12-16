class CycleGenerationService
  LOCK_NAMESPACE = 2026
  LOCK_ID = 1

  def call
    Cycle.transaction do
      Cycle.connection.execute(
        "SELECT pg_advisory_xact_lock(#{LOCK_NAMESPACE}, #{LOCK_ID})"
      )

      latest_cycle = Cycle.order(cycle_number: :desc).first

      next_cycle_number = latest_cycle ? latest_cycle.cycle_number + 1 : 1

      dispatch_due_on =
        Cycle::FIRST_DISPATCH_DATE.advance(
          months: (next_cycle_number - 1) * Cycle::CYCLE_DURATION_MONTHS
        )

      Cycle.create!(
        cycle_number: next_cycle_number,
        contribution_starts_on: dispatch_due_on.advance(
          months: -Cycle::CYCLE_DURATION_MONTHS
        ),
        contribution_ends_on: dispatch_due_on - 1.day,
        dispatch_due_on: dispatch_due_on
      )

      :created
    end
  end
end
