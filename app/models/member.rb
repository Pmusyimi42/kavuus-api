
class Member < ApplicationRecord
  belongs_to :user
  has_many :monthly_contributions, dependent: :restrict_with_error

  has_many :approved_applications,
           class_name: "MembershipApplication",
           foreign_key: "approved_by_id",
           dependent: :nullify

  has_many :payments, dependent: :restrict_with_error

  has_many :verified_payments,
          class_name: "Payment",
          foreign_key: "verified_by_id",
          dependent: :restrict_with_error

  has_many :payment_allocations,
         through: :payments

  before_validation :assign_membership_number, on: :create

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

  private

  def assign_membership_number
    self.membership_number ||= self.class.next_membership_number
  end
end
