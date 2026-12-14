class Api::FinesController < Api::BaseController
  before_action :require_active_member

  def index
    member = Current.user.member

    fines = member.fines
                  .includes(:monthly_contribution)
                  .order(assessed_on: :desc, id: :desc)
                  .map do |fine|
      amount_paid = fine.amount_paid
      outstanding_balance = fine.amount - amount_paid

      {
        id: fine.id,
        amount: format("%.2f", fine.amount),
        amount_paid: format("%.2f", amount_paid),
        outstanding_balance: format("%.2f", outstanding_balance),
        assessed_on: fine.assessed_on,
        contribution_month: fine.monthly_contribution.contribution_month
      }
    end

    render json: { fines: fines }
  end
end
