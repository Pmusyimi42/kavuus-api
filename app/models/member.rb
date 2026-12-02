
class Member < ApplicationRecord
  belongs_to :user

  has_many :approved_applications,
           class_name: "MembershipApplication",
           foreign_key: "approved_by_id",
           dependent: :nullify

  STATUSES = %w[pending active suspended exited].freeze

  validates :membership_number, presence: true, uniqueness: true
  validates :full_name, presence: true
  validates :phone_number, presence: true
  validates :date_joined, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  validates :user_id, uniqueness: true
end
