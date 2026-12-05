class Fine < ApplicationRecord
  belongs_to :member
  belongs_to :monthly_contribution

  has_many :payment_allocations,
         as: :allocatable,
         dependent: :restrict_with_error

  has_many :member_credit_transactions,
         dependent: :restrict_with_error

  validates :amount,
            numericality: { greater_than: 0 }

  validates :assessed_on, presence: true

  validates :assessed_on,
            uniqueness: { scope: :monthly_contribution_id }

  validate :member_must_match_contribution

  def amount_paid
    normal_payments = payment_allocations.sum(:amount)

    credit_payments = member_credit_transactions
                        .where(transaction_type: "debit")
                        .sum(:amount)

    normal_payments + credit_payments
  end

  def outstanding_balance
    amount - amount_paid
  end

  private

  def member_must_match_contribution
    return if member.nil? || monthly_contribution.nil?
    return if member_id == monthly_contribution.member_id

    errors.add(:member, "must own the monthly contribution")
  end
end
