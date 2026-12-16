class MonthlyContribution < ApplicationRecord
  belongs_to :member
  has_many :payment_allocations,
         as: :allocatable,
         dependent: :restrict_with_error

  has_many :member_credit_transactions,
         dependent: :restrict_with_error

  validates :contribution_month, presence: true
  validates :contribution_month,
            uniqueness: { scope: :member_id }

  validates :amount_due,
            numericality: { greater_than: 0 }

  validate :contribution_month_must_be_first_day

  def amount_paid
    normal_payments = payment_allocations.sum(:amount)

    credit_payments = member_credit_transactions
                        .where(transaction_type: "debit")
                        .sum(:amount)

    normal_payments + credit_payments
  end

  def amount_paid_by(date)
    normal_payments = payment_allocations
                        .joins(:payment)
                        .where(payments: { status: "verified" })
                        .where("payments.payment_date <= ?", date)
                        .sum(:amount)

    credit_payments = member_credit_transactions
                        .where(transaction_type: "debit")
                        .where("transaction_date <= ?", date)
                        .sum(:amount)

    normal_payments + credit_payments
  end

  def outstanding_balance
    amount_due - amount_paid
  end

  private

  def contribution_month_must_be_first_day
    return if contribution_month.blank?
    return if contribution_month.day == 1

    errors.add(:contribution_month, "must be the first day of the month")
  end
end
