class Payment < ApplicationRecord
  belongs_to :member
  has_many :payment_allocations, dependent: :restrict_with_error

  belongs_to :verifier,
             class_name: "Member",
             foreign_key: "verified_by_id",
             optional: true

  METHODS = %w[mpesa cash bank_transfer].freeze
  STATUSES = %w[pending verified rejected].freeze

  validates :amount,
            numericality: { greater_than: 0 }

  validates :payment_date, presence: true

  validates :payment_method,
            presence: true,
            inclusion: { in: METHODS }

  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  validate :verification_details_consistency

  def verify!(verifier:)
    with_lock do
      unless status == "pending"
        errors.add(:status, "can only verify pending payments")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      update!(
        status: "verified",
        verifier: verifier,
        verified_at: Time.current
      )
    end
  end

  def reject!
    with_lock do
      unless status == "pending"
        errors.add(:status, "can only reject pending payments")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      update!(status: "rejected")
    end
  end

  private

  def verification_details_consistency
    if status == "verified"
      errors.add(:verified_at, "must be present") if verified_at.blank?
      errors.add(:verifier, "must be present") if verifier.nil?
    elsif verified_at.present? || verifier.present?
      errors.add(:base, "Verification details require verified status")
    end
  end
end
