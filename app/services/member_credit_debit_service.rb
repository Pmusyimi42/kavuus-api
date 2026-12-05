class MemberCreditDebitService
  def initialize(member:, amount:, transaction_date: Date.current,
                 monthly_contribution: nil, fine: nil)
    @member = member
    @amount = amount
    @transaction_date = transaction_date
    @monthly_contribution = monthly_contribution
    @fine = fine
  end

  def call
    obligation = @monthly_contribution || @fine

    unless @monthly_contribution.present? ^ @fine.present?
      raise ArgumentError, "Provide exactly one obligation"
    end

    MemberCreditTransaction.transaction do
      @member.with_lock do
        obligation.with_lock do
          MemberCreditTransaction.create!(
            member: @member,
            monthly_contribution: @monthly_contribution,
            fine: @fine,
            transaction_type: "debit",
            amount: @amount,
            transaction_date: @transaction_date
          )
        end
      end
    end
  end
end
