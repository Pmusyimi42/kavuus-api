class MonthlyContribution < ApplicationRecord
  belongs_to :member
  has_many :payment_allocations,
         as: :allocatable,
         dependent: :restrict_with_error

  validates :contribution_month, presence: true
  validates :contribution_month,
            uniqueness: { scope: :member_id }

  validates :amount_due,
            numericality: { greater_than: 0 }

  validate :contribution_month_must_be_first_day

  def amount_paid
    payment_allocations.sum(:amount)
  end

  def amount_paid_by(date)
    payment_allocations
      .joins(:payment)
      .where(payments: { status: "verified" })
      .where("payments.payment_date <= ?", date)
      .sum(:amount)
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
