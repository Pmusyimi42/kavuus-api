class Payment < ApplicationRecord
  belongs_to :member
  has_many :payment_allocations, dependent: :restrict_with_error
  has_many :payment_distributions, dependent: :restrict_with_error

  belongs_to :verifier,
             class_name: "Member",
             foreign_key: "verified_by_id",
             optional: true

  belongs_to :reviewer,
           class_name: "Member",
           foreign_key: "reviewed_by_id",
           optional: true

  METHODS = %w[mpesa cash bank_transfer].freeze
  STATUSES = %w[pending verified rejected].freeze

  validates :amount,
            numericality: { greater_than: 0 }

  validates :received_amount,
          numericality: { greater_than_or_equal_to: 0 },
          allow_nil: true

  validates :payment_date, presence: true

  validates :payment_method,
            presence: true,
            inclusion: { in: METHODS }

  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  validate :verification_details_consistency

  validate :review_details_consistency
  before_update :prevent_modification_after_review

  def review!(actual_amount:, reviewer:)
    with_lock do
      unless status == "pending"
        errors.add(:status, "can only review pending payments")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      self.received_amount = actual_amount

      if received_amount.nil? || !valid?
        errors.add(:received_amount, "must be provided") if received_amount.nil?
        raise ActiveRecord::RecordInvalid.new(self)
      end

      lock_review_members!(reviewer)
      review_time = Time.current

      # Reject the payment if the actual amount differs.
      if received_amount != amount
        update_review!(
          status: "rejected",
          reviewer: reviewer,
          reviewed_at: review_time
        )

        next :rejected
      end

      # Confirm that all declared distributions add up to the payment.
      distribution_total = payment_distributions.sum(:amount)

      unless distribution_total == amount
        errors.add(
          :payment_distributions,
          "must total the declared payment amount"
        )
        raise ActiveRecord::RecordInvalid.new(self)
      end

      # Verify the payment.
      update_review!(
        status: "verified",
        reviewer: reviewer,
        reviewed_at: review_time,
        verifier: reviewer,
        verified_at: review_time
      )

      # Allocate each recipient's share.
      payment_distributions.each do |distribution|
        PaymentAllocationService.new(
          payment_distribution: distribution
        ).call
      end

      :verified
    end
  end

  private

  def lock_review_members!(reviewer)
    member_ids = payment_distributions.pluck(:member_id)
    member_ids << reviewer.id if reviewer

    Member.where(id: member_ids.uniq)
          .order(:id)
          .lock
          .load
  end

  def verification_details_consistency
    if status == "verified"
      errors.add(:verified_at, "must be present") if verified_at.blank?
      errors.add(:verifier, "must be present") if verifier.nil?
    elsif verified_at.present? || verifier.present?
      errors.add(:base, "Verification details require verified status")
    end
  end

  def review_details_consistency
    if %w[verified rejected].include?(status)
      errors.add(:reviewer, "must be present") if reviewer.nil?
      errors.add(:reviewed_at, "must be present") if reviewed_at.blank?
    elsif reviewer.present? || reviewed_at.present?
      errors.add(:base, "Review details require a reviewed payment")
    end
  end

  def prevent_modification_after_review
    # Reviewed payments cannot be changed again.
    if status_in_database != "pending"
      errors.add(:base, "Reviewed payments cannot be modified")
      throw :abort
    end

    # Allow ordinary edits while the payment is still pending.
    return unless will_save_change_to_status?

    # Allow status changes only through review!.
    return if @review_in_progress

    errors.add(:status, "can only be changed through review!")
    throw :abort
  end

  def update_review!(attributes)
    @review_in_progress = true
    update!(attributes)
  ensure
    @review_in_progress = false
  end
end
