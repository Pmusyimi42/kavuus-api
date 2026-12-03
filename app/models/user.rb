class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_one :member, dependent: :destroy

 has_one :activated_membership_application,
        class_name: "MembershipApplication",
        foreign_key: "activated_user_id",
        dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
