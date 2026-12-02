
class MembershipApplication < ApplicationRecord
  STATUSES = %w[pending approved rejected].freeze

  belongs_to :approver,
             class_name: "Member",
             foreign_key: "approved_by_id",
             optional: true

  validates :full_name, presence: true
  validates :phone_number, presence: true
  validates :email_address, presence: true
  validates :status, inclusion: { in: STATUSES }

  validate :approval_requires_approver
  validate :activation_requires_approval

  private

  def approval_requires_approver
    if status == "approved" && approved_by.nil?
      errors.add(:approver, "must be present when approving an application")
    end
  end

  def activation_requires_approval
    if activated_at.present? && status != "approved"
      errors.add(:activated_at, "requires an approved application")
    end
  end
end
