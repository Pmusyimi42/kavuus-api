class PaymentAllocationService
  def initialize(payment_distribution:)
    @payment_distribution = payment_distribution
    @member = payment_distribution.member
    @payment = payment_distribution.payment
    @remaining_amount = payment_distribution.amount
  end

  def call
    @payment.with_lock do
      unless @payment.status == "verified"
        raise "Payment must be verified before allocation"
      end

      @payment_distribution.with_lock do
        @member.with_lock do
          already_processed =
            @payment_distribution.payment_allocations.exists? ||
            MemberCreditTransaction.exists?(
              payment: @payment,
              member: @member,
              transaction_type: "credit"
            )

          if already_processed
            raise "Payment distribution has already been processed"
          end

          @remaining_amount = @payment_distribution.amount

          ActiveRecord::Base.transaction do
            allocate_to_fines
            allocate_to_contributions
            record_remaining_credit
          end
        end
      end
    end
  end

  private

  def allocate_to_fines
    fines = Fine.where(member: @member)
                .order(:assessed_on, :id)

    fines.each do |fine|
      break unless @remaining_amount.positive?

      fine.with_lock do
        amount_to_allocate = [
          @remaining_amount,
          fine.outstanding_balance
        ].min

        next unless amount_to_allocate.positive?

        PaymentAllocation.create!(
          payment: @payment,
          payment_distribution: @payment_distribution,
          allocatable: fine,
          amount: amount_to_allocate
        )

        @remaining_amount -= amount_to_allocate
      end
    end
  end

  def allocate_to_contributions
    contributions = MonthlyContribution.where(member: @member)
                                      .order(:contribution_month, :id)

    contributions.each do |contribution|
      break unless @remaining_amount.positive?

      contribution.with_lock do
        amount_to_allocate = [
          @remaining_amount,
          contribution.outstanding_balance
        ].min

        next unless amount_to_allocate.positive?

        PaymentAllocation.create!(
          payment: @payment,
          payment_distribution: @payment_distribution,
          allocatable: contribution,
          amount: amount_to_allocate
        )

        @remaining_amount -= amount_to_allocate
      end
    end
  end

  def record_remaining_credit
    return unless @remaining_amount.positive?

    MemberCreditTransaction.create!(
      member: @member,
      payment: @payment,
      transaction_type: "credit",
      amount: @remaining_amount,
      transaction_date: @payment.payment_date
    )

    @remaining_amount = 0
  end
end
