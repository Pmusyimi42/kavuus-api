class PaymentAllocation < ApplicationRecord
  belongs_to :payment
  belongs_to :allocatable, polymorphic: true
  belongs_to :payment_distribution

  validates :amount,
            numericality: { greater_than: 0 }

  validate :payment_must_be_verified
  validate :allocatable_type_must_be_supported
  validate :allocation_must_not_exceed_payment
  validate :allocation_must_not_exceed_obligation
  validate :distribution_must_belong_to_payment
  validate :recipient_must_match_obligation
  validate :allocation_must_not_exceed_distribution

  before_update :prevent_modification
  before_destroy :prevent_deletion

  private

  def payment_must_be_verified
    return if payment&.status == "verified"

    errors.add(:payment, "must be verified before allocation")
  end

  def allocation_must_not_exceed_payment
    return if payment.nil? || amount.nil?
    return unless amount.positive?

    already_allocated = payment.payment_allocations
                                .where.not(id: id)
                                .sum(:amount)

    if already_allocated + amount > payment.amount
      errors.add(:amount, "exceeds the remaining payment balance")
    end
  end

  def allocation_must_not_exceed_obligation
    return if allocatable.nil? || amount.nil?

    supported_type = allocatable.is_a?(Fine) ||
                    allocatable.is_a?(MonthlyContribution)

    return unless supported_type
    return unless amount.positive?

    normal_payments = allocatable.payment_allocations
                             .where.not(id: id)
                             .sum(:amount)

    credit_payments = allocatable.member_credit_transactions
                                .where(transaction_type: "debit")
                                .sum(:amount)

    already_paid = normal_payments + credit_payments

    if already_paid + amount > obligation_amount
      errors.add(:amount, "exceeds the outstanding obligation balance")
    end
  end

  def distribution_must_belong_to_payment
    return if payment.nil? || payment_distribution.nil?
    return if payment_distribution.payment_id == payment_id

    errors.add(:payment_distribution, "must belong to the same payment")
  end

  def recipient_must_match_obligation
    return if payment_distribution.nil? || allocatable.nil?

    supported_type = allocatable.is_a?(Fine) ||
                    allocatable.is_a?(MonthlyContribution)

    return unless supported_type

    return if payment_distribution.member_id == allocatable.member_id

    errors.add(:allocatable, "must belong to the distribution recipient")
  end

  def allocation_must_not_exceed_distribution
    return if payment_distribution.nil? || amount.nil?
    return unless amount.positive?

    already_allocated = PaymentAllocation
                          .where(payment_distribution: payment_distribution)
                          .where.not(id: id)
                          .sum(:amount)

    if already_allocated + amount > payment_distribution.amount
      errors.add(:amount, "exceeds the remaining distribution balance")
    end
  end

  def obligation_amount
    allocatable.is_a?(MonthlyContribution) ? allocatable.amount_due : allocatable.amount
  end

  def allocatable_type_must_be_supported
    return if allocatable.nil?
    return if allocatable.is_a?(Fine) ||
              allocatable.is_a?(MonthlyContribution)

    errors.add(:allocatable, "must be a fine or monthly contribution")
  end

  def prevent_modification
    errors.add(:base, "Payment allocations cannot be modified")
    throw :abort
  end

  def prevent_deletion
    errors.add(:base, "Payment allocations cannot be deleted")
    throw :abort
  end
end
