class PaymentDistribution < ApplicationRecord
  belongs_to :payment
  belongs_to :member

  has_many :payment_allocations, dependent: :restrict_with_error

  around_save :with_pending_payment_lock
  before_destroy :prevent_destroy_unless_payment_pending

  validates :amount,
            numericality: { greater_than: 0 }

  validates :member_id,
            uniqueness: { scope: :payment_id }

  validate :payment_must_be_pending

  private

  def payment_must_be_pending
    return if payment&.status == "pending"

    errors.add(:payment, "must be pending to add or change distributions")
  end

  def with_pending_payment_lock
    payment.with_lock do
      if payment.status == "pending"
        yield
      else
        errors.add(:payment, "must be pending to add or change distributions")
      end
    end
  end

  def prevent_destroy_unless_payment_pending
    payment.with_lock do
      unless payment.status == "pending"
        errors.add(
          :payment,
          "must be pending to add, change or delete distributions"
        )
        throw :abort
      end
    end
  end
end
