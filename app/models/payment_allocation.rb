class PaymentAllocation < ApplicationRecord
  belongs_to :payment
  belongs_to :allocatable, polymorphic: true

  validates :amount,
            numericality: { greater_than: 0 }

  validate :payment_must_be_verified
  validate :allocation_must_not_exceed_payment
  validate :allocation_must_not_exceed_contribution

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

  def allocation_must_not_exceed_contribution
    return unless allocatable.is_a?(MonthlyContribution)
    return if amount.nil? || !amount.positive?

    already_allocated = allocatable.payment_allocations
                                    .where.not(id: id)
                                    .sum(:amount)

    if already_allocated + amount > allocatable.amount_due
      errors.add(:amount, "exceeds the outstanding contribution balance")
    end
  end
end
