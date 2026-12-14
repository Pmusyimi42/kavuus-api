class Api::ContributionsController < Api::BaseController
  before_action :require_active_member

  def index
    member = Current.user.member

    contributions = member.monthly_contributions
                          .order(contribution_month: :desc)
                          .map do |contribution|
      amount_paid = contribution.amount_paid
      outstanding_balance = contribution.amount_due - amount_paid

      {
        id: contribution.id,
        contribution_month: contribution.contribution_month,
        amount_due: format("%.2f", contribution.amount_due),
        amount_paid: format("%.2f", amount_paid),
        outstanding_balance: format("%.2f", outstanding_balance)
      }
    end

    render json: { contributions: contributions }
  end
end
