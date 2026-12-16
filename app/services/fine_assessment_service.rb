class FineAssessmentService
  FINE_AMOUNT = 100.00

  def initialize(assessment_date: Date.current)
    @assessment_date = assessment_date
  end

  def call
    return 0 unless @assessment_date.day == 6

    contributions = MonthlyContribution.where(
      contribution_month: ..@assessment_date.beginning_of_month
    )

    created_count = 0

    contributions.find_each do |contribution|
      contribution.with_lock do
        next unless eligible_for_fine?(contribution)
        next unless unpaid_by_cutoff?(contribution)

        fine = Fine.find_or_create_by!(
          monthly_contribution: contribution,
          assessed_on: @assessment_date
        ) do |new_fine|
          new_fine.member = contribution.member
          new_fine.amount = FINE_AMOUNT
        end

        created_count += 1 if fine.previously_new_record?
      end
    end

    created_count
  end

  def payment_cutoff_date
    @assessment_date - 1.day
  end

  def eligible_for_fine?(contribution)
    contribution.member.date_joined <= payment_cutoff_date
  end

  def unpaid_by_cutoff?(contribution)
    contribution.amount_paid_by(payment_cutoff_date) < contribution.amount_due
  end

  def assess_fine!(contribution)
    Fine.find_or_create_by!(
      monthly_contribution: contribution,
      assessed_on: @assessment_date
    ) do |fine|
      fine.member = contribution.member
      fine.amount = FINE_AMOUNT
    end
  end
end
