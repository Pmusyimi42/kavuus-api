class LeadershipAppointment < ApplicationRecord
  POSITIONS = %w[
    chairperson
    vice_chairperson
    treasurer
    secretary
  ].freeze

  belongs_to :member

  before_validation :set_start_date, on: :create

  validates :position, presence: true, inclusion: { in: POSITIONS }
  validates :start_date, presence: true

  validates :position,
            uniqueness: {
              conditions: -> { where(end_date: nil) }
            },
            if: -> { end_date.nil? }

  validates :member_id,
            uniqueness: {
              conditions: -> { where(end_date: nil) }
            },
            if: -> { end_date.nil? }

  validate :member_must_be_active, on: :create
  validate :end_date_cannot_precede_start_date
  validate :appointment_details_are_immutable, on: :update
  validate :ended_appointment_cannot_be_reopened, on: :update

  private

  def set_start_date
    self.start_date = Date.current
  end

  def member_must_be_active
    return if member&.status == "active"

    errors.add(:member, "must be an active member to receive an appointment")
  end

  def end_date_cannot_precede_start_date
    return if end_date.blank? || start_date.blank?
    return if end_date >= start_date

    errors.add(:end_date, "cannot be before the appointment start date")
  end

  def appointment_details_are_immutable
    %i[member_id position start_date].each do |attribute|
      if will_save_change_to_attribute?(attribute)
        errors.add(attribute, "cannot be changed after appointment creation")
      end
    end
  end

  def ended_appointment_cannot_be_reopened
    return unless end_date_in_database.present? && will_save_change_to_end_date?

    errors.add(:end_date, "cannot be changed after the appointment has ended")
  end
end
