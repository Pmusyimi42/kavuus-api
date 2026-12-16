class MemberCreditTransaction < ApplicationRecord
  belongs_to :member
  belongs_to :payment, optional: true
  belongs_to :monthly_contribution, optional: true
  belongs_to :fine, optional: true

  TYPES = %w[credit debit].freeze

  validates :transaction_type,
            presence: true,
            inclusion: { in: TYPES }

  validates :amount,
            numericality: { greater_than: 0 }

  validates :transaction_date, presence: true

  validate :member_must_be_payment_recipient
  validate :member_must_match_contribution
  validate :member_must_match_fine
  validate :transaction_links_match_type
  validate :debit_must_not_exceed_available_credit
  validate :debit_must_not_exceed_obligation_balance
  validate :credit_must_not_exceed_payment_distribution

  before_update :prevent_modification
  before_destroy :prevent_deletion


  private

  def member_must_be_payment_recipient
    return unless transaction_type == "credit"
    return if payment.nil? || member.nil?

    return if payment.payment_distributions.exists?(member_id: member_id)

    errors.add(:member, "must be a recipient in the payment distributions")
  end

  def member_must_match_contribution
    return if monthly_contribution.nil?
    return if monthly_contribution.member_id == member_id

    errors.add(:monthly_contribution, "must belong to the same member")
  end

  def member_must_match_fine
    return if fine.nil?
    return if fine.member_id == member_id

    errors.add(:fine, "must belong to the same member")
  end

  def transaction_links_match_type
    if transaction_type == "credit"
      if payment.nil?
        errors.add(:payment, "must be present for a credit")
      end

      if payment.present? && payment.status != "verified"
        errors.add(:payment, "must be verified before creating credit")
      end

      if monthly_contribution.present? || fine.present?
        errors.add(:base, "credits cannot be linked to obligations")
      end

    elsif transaction_type == "debit"
      if payment.present?
        errors.add(:payment, "cannot be linked to a debit")
      end

      if monthly_contribution.present? == fine.present?
        errors.add(:base, "a debit must belong to either a fine or a contribution")
      end
    end
  end

  def debit_must_not_exceed_available_credit
    return unless transaction_type == "debit"
    return if member.nil? || amount.nil?
    return unless amount.positive?

    if amount > member.available_credit
      errors.add(:amount, "exceeds the member's available credit")
    end
  end

  def debit_must_not_exceed_obligation_balance
    return unless transaction_type == "debit"
    return if amount.nil? || !amount.positive?

    obligation = monthly_contribution || fine
    return if obligation.nil?

    if amount > obligation.outstanding_balance
      errors.add(:amount, "exceeds the outstanding obligation balance")
    end
  end

  def prevent_modification
    errors.add(:base, "Credit transactions cannot be modified")
    throw :abort
  end

  def prevent_deletion
    errors.add(:base, "Credit transactions cannot be deleted")
    throw :abort
  end
  def credit_must_not_exceed_payment_distribution
    return unless transaction_type == "credit"
    return if payment.nil? || member.nil? || amount.nil?

    distribution = payment.payment_distributions.find_by(member: member)

    return if distribution.nil?

    other_allocations = payment.payment_allocations
                              .where(payment_distribution: distribution)
                              .sum(:amount)

    other_credits = MemberCreditTransaction
                      .where(
                        payment: payment,
                        member: member,
                        transaction_type: "credit"
                      )
                      .where.not(id: id)
                      .sum(:amount)

    if other_allocations + other_credits + amount > distribution.amount
      errors.add(:amount, "exceeds the payment distribution amount")
    end
  end
end
