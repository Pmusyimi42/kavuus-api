
class MembershipApplication < ApplicationRecord
  STATUSES = %w[pending approved rejected].freeze
  ACTIVATION_TOKEN_EXPIRY = 24.hours

  normalizes :email_address, with: ->(email) { email.strip.downcase }

  belongs_to :reviewer,
             class_name: "Member",
             foreign_key: "reviewed_by_id",
             optional: true

  belongs_to :activated_user,
             class_name: "User",
             optional: true

  validates :full_name, presence: true
  validates :phone_number, presence: true
  validates :email_address, presence: true
  validates :email_address,
            uniqueness: {
              conditions: -> { where(status: %w[pending approved]) }
            }
  validates :status, inclusion: { in: STATUSES }

  validate :review_requires_reviewer
  validate :activation_requires_approval
  validate :activated_application_cannot_change_status

  # Generates a secure activation token for an approved applicant.
  def generate_activation_token!
    unless status == "approved" && activated_at.nil?
      errors.add(
        :base,
        "Only approved, non-activated applications can receive activation tokens"
      )
      raise ActiveRecord::RecordInvalid.new(self)
    end

    raw_token = SecureRandom.urlsafe_base64(32)

    update!(
      activation_token_digest: ActiveSupport::Digest.hexdigest(raw_token),
      activation_token_expires_at: ACTIVATION_TOKEN_EXPIRY.from_now
    )

    raw_token
  end

  # Checks whether a submitted activation token is valid.
  def activation_token_valid?(raw_token)
    return false if raw_token.blank?
    return false unless status == "approved"
    return false if activated_at.present?
    return false if activation_token_digest.blank?
    return false if activation_token_expires_at.blank?
    return false unless activation_token_expires_at.future?

    submitted_digest = ActiveSupport::Digest.hexdigest(raw_token)

    ActiveSupport::SecurityUtils.secure_compare(
      activation_token_digest,
      submitted_digest
    )
  end

  def approve!(reviewer:)
    review!(decision: "approved", reviewer: reviewer)
  end

  def reject!(reviewer:)
    review!(decision: "rejected", reviewer: reviewer)
  end

  def activate_account!(raw_token:, password:, password_confirmation:)
    with_lock do
      unless activation_token_valid?(raw_token)
        errors.add(:base, "Activation link is invalid or expired")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      if password_confirmation.blank?
        errors.add(:base, "Password confirmation can't be blank")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      user = User.new(
        email_address: email_address,
        password: password,
        password_confirmation: password_confirmation
      )

      user.save!

      member = Member.new(
        full_name: full_name,
        phone_number: phone_number,
        date_joined: Date.current,
        status: "active",
        user: user
      )

      member.save!

      update!(
        activated_user: user,
        activated_at: Time.current,
        activation_token_digest: nil,
        activation_token_expires_at: nil
      )

      member
    end
  end

  private

  def review!(decision:, reviewer:)
    with_lock do
      unless status == "pending"
        errors.add(:status, "has already been reviewed")
        raise ActiveRecord::RecordInvalid.new(self)
      end

      update!(
        status: decision,
        reviewer: reviewer,
        reviewed_at: Time.current
      )
    end
  end

  def review_requires_reviewer
    if %w[approved rejected].include?(status) && reviewer.nil?
      errors.add(:reviewer, "must be present when reviewing an application")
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
