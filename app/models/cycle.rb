class Cycle < ApplicationRecord
  CYCLE_DURATION_MONTHS = 4
  FIRST_DISPATCH_DATE = Date.new(2026, 5, 6)

  validates :cycle_number,
            presence: true,
            numericality: {
              only_integer: true,
              greater_than: 0
            },
            uniqueness: true

  validates :contribution_starts_on,
            :contribution_ends_on,
            :dispatch_due_on,
            presence: true

  validates :dispatch_due_on, uniqueness: true

  validate :dates_must_follow_official_schedule

  private

  def dates_must_follow_official_schedule
    return if cycle_number.blank? || cycle_number <= 0

    return if contribution_starts_on.blank? ||
              contribution_ends_on.blank? ||
              dispatch_due_on.blank?

    expected_dispatch_date =
      FIRST_DISPATCH_DATE.advance(
        months: (cycle_number - 1) * CYCLE_DURATION_MONTHS
      )

    expected_start_date =
      expected_dispatch_date.advance(months: -CYCLE_DURATION_MONTHS)

    expected_end_date = expected_dispatch_date - 1.day

    unless contribution_starts_on == expected_start_date
      errors.add(
        :contribution_starts_on,
        "does not match the official cycle schedule"
      )
    end

    unless contribution_ends_on == expected_end_date
      errors.add(
        :contribution_ends_on,
        "does not match the official cycle schedule"
      )
    end

    unless dispatch_due_on == expected_dispatch_date
      errors.add(
        :dispatch_due_on,
        "does not match the official dispatch schedule"
      )
    end
  end
end
