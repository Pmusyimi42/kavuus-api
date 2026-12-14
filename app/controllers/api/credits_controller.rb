class Api::CreditsController < Api::BaseController
  before_action :require_active_member

  def show
    member = Current.user.member

    transactions = member.member_credit_transactions
                         .includes(:monthly_contribution, :fine)
                         .order(transaction_date: :desc, id: :desc)
                         .map do |transaction|
      {
        id: transaction.id,
        transaction_type: transaction.transaction_type,
        amount: format("%.2f", transaction.amount),
        transaction_date: transaction.transaction_date,
        payment_id: transaction.payment_id,
        monthly_contribution_id: transaction.monthly_contribution_id,
        contribution_month: transaction.monthly_contribution&.contribution_month,
        fine_id: transaction.fine_id,
        assessed_on: transaction.fine&.assessed_on
      }
    end

    render json: {
      available_credit: format("%.2f", member.available_credit),
      transactions: transactions
    }
  end
end
