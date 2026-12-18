class RotationSchedule < ApplicationRecord
  STATUSES = %w[preparing active completed cancelled].freeze

  validates :dispatch_amount,
            presence: true,
            numericality: { greater_than: 0 }

  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  validate :valid_lifecycle_details

  validate :valid_status_transition, on: :update

  validate :dispatch_amount_immutable_after_activation, on: :update

  belongs_to :started_by,
             class_name: "Member",
             optional: true

  belongs_to :completed_by,
             class_name: "Member",
             optional: true

  belongs_to :cancelled_by,
             class_name: "Member",
             optional: true


  private

  def valid_status_transition
    return unless will_save_change_to_status?

    previous_status = status_in_database

    allowed_transitions = {
      "preparing" => %w[active cancelled],
      "active" => %w[completed],
      "completed" => [],
      "cancelled" => []
    }

    return if allowed_transitions.fetch(previous_status, []).include?(status)

    errors.add(:status, "cannot transition from #{previous_status} to #{status}")
  end

  def valid_lifecycle_details
    case status
    when "preparing"
      errors.add(:started_at, "must be blank while preparing") if started_at.present?
      errors.add(:started_by, "must be blank while preparing") if started_by_id.present?
      errors.add(:completed_at, "must be blank while preparing") if completed_at.present?
      errors.add(:completed_by, "must be blank while preparing") if completed_by_id.present?
      errors.add(:cancelled_at, "must be blank while preparing") if cancelled_at.present?
      errors.add(:cancelled_by, "must be blank while preparing") if cancelled_by_id.present?
      errors.add(:cancellation_reason, "must be blank while preparing") if cancellation_reason.present?

    when "active"
      errors.add(:started_at, "must be present when active") if started_at.blank?
      errors.add(:started_by, "must be present when active") if started_by_id.blank?
      errors.add(:completed_at, "must be blank while active") if completed_at.present?
      errors.add(:completed_by, "must be blank while active") if completed_by_id.present?
      errors.add(:cancelled_at, "must be blank while active") if cancelled_at.present?
      errors.add(:cancelled_by, "must be blank while active") if cancelled_by_id.present?
      errors.add(:cancellation_reason, "must be blank while active") if cancellation_reason.present?

    when "completed"
      errors.add(:started_at, "must be present when completed") if started_at.blank?
      errors.add(:started_by, "must be present when completed") if started_by_id.blank?
      errors.add(:completed_at, "must be present when completed") if completed_at.blank?
      errors.add(:completed_by, "must be present when completed") if completed_by_id.blank?
      errors.add(:cancelled_at, "must be blank when completed") if cancelled_at.present?
      errors.add(:cancelled_by, "must be blank when completed") if cancelled_by_id.present?
      errors.add(:cancellation_reason, "must be blank when completed") if cancellation_reason.present?

    when "cancelled"
      errors.add(:started_at, "must be blank when cancelled") if started_at.present?
      errors.add(:started_by, "must be blank when cancelled") if started_by_id.present?
      errors.add(:completed_at, "must be blank when cancelled") if completed_at.present?
      errors.add(:completed_by, "must be blank when cancelled") if completed_by_id.present?
      errors.add(:cancelled_at, "must be present when cancelled") if cancelled_at.blank?
      errors.add(:cancelled_by, "must be present when cancelled") if cancelled_by_id.blank?
      errors.add(:cancellation_reason, "must be present when cancelled") if cancellation_reason.blank?
    end
  end

  def dispatch_amount_immutable_after_activation
    return unless will_save_change_to_dispatch_amount?

    previous_status = status_in_database

    return if previous_status == "preparing" && status != "active"

    errors.add(:dispatch_amount, "cannot be changed after rotation activation")
  end
end
