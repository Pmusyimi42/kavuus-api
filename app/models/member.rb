
class Member < ApplicationRecord
  belongs_to :user
  has_many :monthly_contributions, dependent: :restrict_with_error
  has_many :fines, dependent: :restrict_with_error
  has_many :leadership_appointments, dependent: :restrict_with_error


  has_many :reviewed_applications,
           class_name: "MembershipApplication",
           foreign_key: "reviewed_by_id",
           dependent: :nullify

  has_many :payments, dependent: :restrict_with_error
  has_many :payment_distributions, dependent: :restrict_with_error

  has_many :verified_payments,
          class_name: "Payment",
          foreign_key: "verified_by_id",
          dependent: :restrict_with_error

  has_many :payment_allocations,
         through: :payments

  has_many :member_credit_transactions,
         dependent: :restrict_with_error

  before_validation :assign_membership_number, on: :create
  after_update :end_active_leadership_appointments,
             if: :leadership_ineligibility_status_changed?

  STATUSES = %w[pending active suspended exited].freeze

  validates :membership_number, presence: true, uniqueness: true
  validates :full_name, presence: true
  validates :phone_number, presence: true
  validates :date_joined, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  validates :user_id, uniqueness: true

  def self.next_membership_number
    number = connection.select_value(
      "SELECT nextval('membership_number_seq')"
    )

    format("KAV-%04d", number)
  end

  def available_credit
    credits = member_credit_transactions
                .where(transaction_type: "credit")
                .sum(:amount)

    debits = member_credit_transactions
              .where(transaction_type: "debit")
              .sum(:amount)

    credits - debits
  end

  def can_review_membership_applications?
    return false unless status == "active"

    leadership_appointments.where(
      position: %w[chairperson vice_chairperson],
      end_date: nil
    ).exists?
  end

  private

  def assign_membership_number
    self.membership_number ||= self.class.next_membership_number
  end

  def leadership_ineligibility_status_changed?
    saved_change_to_status? && %w[suspended exited].include?(status)
  end

  def end_active_leadership_appointments
    leadership_appointments.where(end_date: nil).find_each do |appointment|
      appointment.update!(end_date: Date.current)
    end
  end
end
