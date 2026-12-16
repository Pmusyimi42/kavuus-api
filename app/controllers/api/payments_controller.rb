class Api::PaymentsController < Api::BaseController
  before_action :require_active_member

  def index
    member = Current.user.member

    payments = member.payments
                     .includes(payment_distributions: :member)
                     .order(payment_date: :desc, id: :desc)
                     .map do |payment|
      distributions = payment.payment_distributions
                             .sort_by(&:id)
                             .map do |distribution|
        {
          member_id: distribution.member_id,
          member_name: distribution.member.full_name,
          membership_number: distribution.member.membership_number,
          amount: format("%.2f", distribution.amount)
        }
      end

      {
        id: payment.id,
        amount: format("%.2f", payment.amount),
        received_amount: payment.received_amount.nil? ? nil : format("%.2f", payment.received_amount),
        payment_date: payment.payment_date,
        payment_method: payment.payment_method,
        status: payment.status,
        distributions: distributions
      }
    end

    render json: { payments: payments }
  end
end
