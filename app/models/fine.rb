class Fine < ApplicationRecord
  belongs_to :member
  belongs_to :monthly_contribution

  validates :amount,
            numericality: { greater_than: 0 }

  validates :assessed_on, presence: true

  validates :assessed_on,
            uniqueness: { scope: :monthly_contribution_id }

  validate :member_must_match_contribution

  private

  def member_must_match_contribution
    return if member.nil? || monthly_contribution.nil?
    return if member_id == monthly_contribution.member_id

    errors.add(:member, "must own the monthly contribution")
  end
end
