class Api::ReceivedPaymentsController < Api::BaseController
  before_action :require_active_member

  def index
    member = Current.user.member

    credited_amounts = member.member_credit_transactions
                             .where(transaction_type: "credit")
                             .group(:payment_id)
                             .sum(:amount)

    distributions = member.payment_distributions
                          .joins(:payment)
                          .includes(:payment_allocations, payment: :member)
                          .order("payments.payment_date DESC",
                                 "payment_distributions.id DESC")

    received_payments = distributions.map do |distribution|
      payment = distribution.payment
      allocations = distribution.payment_allocations

      allocated_to_fines = allocations
                             .select { |allocation| allocation.allocatable_type == "Fine" }
                             .sum(&:amount)

      allocated_to_contributions = allocations
                                     .select { |allocation| allocation.allocatable_type == "MonthlyContribution" }
                                     .sum(&:amount)

      credited_amount = if payment.status == "verified"
                          credited_amounts.fetch(payment.id, 0)
      else
                          0
      end

      {
        id: distribution.id,
        payment_id: payment.id,
        payer_name: payment.member.full_name,
        payer_membership_number: payment.member.membership_number,
        payment_date: payment.payment_date,
        payment_method: payment.payment_method,
        status: payment.status,
        distribution_amount: format("%.2f", distribution.amount),
        allocated_to_fines: format("%.2f", allocated_to_fines),
        allocated_to_contributions: format("%.2f", allocated_to_contributions),
        credited_amount: format("%.2f", credited_amount)
      }
    end

    render json: { received_payments: received_payments }
  end
end
