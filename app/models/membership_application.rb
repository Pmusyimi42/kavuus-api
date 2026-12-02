
class MembershipApplication < ApplicationRecord
  STATUSES = %w[pending approved rejected].freeze
  normalizes :email_address, with: ->(email) { email.strip.downcase }

  belongs_to :approver,
             class_name: "Member",
             foreign_key: "approved_by_id",
             optional: true

  validates :full_name, presence: true
  validates :phone_number, presence: true
  validates :email_address, presence: true
  validates :email_address,
          uniqueness: {
            conditions: -> { where(status: %w[pending approved]) }
          }
  validates :status, inclusion: { in: STATUSES }

  validate :approval_requires_approver
  validate :activation_requires_approval
  validate :activated_application_cannot_change_status

  private

  def approval_requires_approver
    if status == "approved" && approver.nil?
      errors.add(:approver, "must be present when approving an application")
    end
  end

  def activation_requires_approval
    if activated_at.present? && status != "approved"
      errors.add(:activated_at, "requires an approved application")
    end
  end

  def activated_application_cannot_change_status
    if activated_at_in_database.present? && will_save_change_to_status?
      errors.add(:status, "cannot be changed after account activation")
    end
  end
end
