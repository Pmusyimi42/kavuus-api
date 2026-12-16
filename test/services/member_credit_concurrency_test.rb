
require "test_helper"

class MemberCreditConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    user = User.create!(
      email_address: "concurrency-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @member = Member.create!(
      user: user,
      full_name: "Concurrency Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )

    @payment = Payment.create!(
      member: @member,
      amount: 3000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )

    @payment.payment_distributions.create!(
      member: @member,
      amount: 3000
    )

    @payment.review!(
      actual_amount: 3000,
      reviewer: @member
    )

    @contribution = MonthlyContribution.create!(
      member: @member,
      contribution_month: Date.new(2027, 1, 1),
      amount_due: 2000
    )
  end

  teardown do
    if @member
      MemberCreditTransaction.where(member_id: @member.id).delete_all

      distribution_ids = PaymentDistribution.where(member_id: @member.id).select(:id)
      PaymentAllocation.where(payment_distribution_id: distribution_ids).delete_all

      PaymentDistribution.where(member_id: @member.id).delete_all
      Payment.where(member_id: @member.id).delete_all
      MonthlyContribution.where(member_id: @member.id).delete_all

      Member.where(id: @member.id).delete_all
      User.where(id: @member.user_id).delete_all
    end
  end

  test "concurrent credit debits cannot overspend member credit" do
    ready = Queue.new
    start = Queue.new
    results = Queue.new

    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          begin
            member = Member.find(@member.id)
            contribution = MonthlyContribution.find(@contribution.id)

            MemberCreditDebitService.new(
              member: member,
              monthly_contribution: contribution,
              amount: 2000
            ).call

            results << :success
          rescue ActiveRecord::RecordInvalid
            results << :rejected
          rescue StandardError => error
            results << error
          end
        end
      end
    end

    2.times { ready.pop }
    2.times { start << true }

    threads.each(&:join)

    outcomes = 2.times.map { results.pop }

    assert_equal 1, outcomes.count(:success)
    assert_equal 1, outcomes.count(:rejected)

    @member.reload
    @contribution.reload

    assert_equal 1000, @member.available_credit
    assert_equal 0, @contribution.outstanding_balance
  ensure
    threads&.each(&:join)
  end




  test "concurrent payment allocation and credit debit cannot overpay a contribution" do
    # The original payment has already created KSh 3,000 credit.

    payment = Payment.create!(
      member: @member,
      amount: 2000,
      payment_date: Date.current,
      payment_method: "mpesa",
      status: "pending"
    )

    payment.payment_distributions.create!(
      member: @member,
      amount: 2000
    )

    payment_id = payment.id
    member_id = @member.id
    contribution_id = @contribution.id

    ready = Queue.new
    start = Queue.new
    results = Queue.new

    threads = [
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          begin
            payment = Payment.find(payment_id)

            payment.review!(
              actual_amount: 2000,
              reviewer: Member.find(member_id)
            )

            results << [ :payment, :success ]
          rescue StandardError => error
            results << [ :payment, error ]
          end
        end
      end,

      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          begin
            member = Member.find(member_id)
            contribution = MonthlyContribution.find(contribution_id)

            MemberCreditDebitService.new(
              member: member,
              monthly_contribution: contribution,
              amount: 2000
            ).call

            results << [ :credit, :success ]
          rescue ActiveRecord::RecordInvalid
            results << [ :credit, :rejected ]
          rescue StandardError => error
            results << [ :credit, error ]
          end
        end
      end
    ]

    2.times { ready.pop }
    2.times { start << true }
    threads.each(&:join)

    outcomes = 2.times.map { results.pop }

    outcomes.each do |operation, outcome|
      raise outcome if outcome.is_a?(Exception)
    end

    assert_includes outcomes, [ :payment, :success ]

    credit_result = outcomes.find { |operation, _| operation == :credit }
    assert_includes [ :success, :rejected ], credit_result.last

    @member.reload
    @contribution.reload

    assert_equal 0, @contribution.outstanding_balance
    assert_equal 3000, @member.available_credit
  ensure
    threads&.each(&:join)
  end


test "concurrent payments cannot overpay the same contribution" do
    payments = 2.times.map do
      payment = Payment.create!(
        member: @member,
        amount: 1500,
        payment_date: Date.current,
        payment_method: "mpesa",
        status: "pending"
      )

      payment.payment_distributions.create!(
        member: @member,
        amount: 1500
      )

      payment
    end

    payment_ids = payments.map(&:id)
    member_id = @member.id

    ready = Queue.new
    start = Queue.new
    results = Queue.new

    threads = payment_ids.map do |payment_id|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          begin
            payment = Payment.find(payment_id)

            payment.review!(
              actual_amount: 1500,
              reviewer: Member.find(member_id)
            )

            results << :success
          rescue StandardError => error
            results << error
          end
        end
      end
    end

    2.times { ready.pop }
    2.times { start << true }
    threads.each(&:join)

    outcomes = 2.times.map { results.pop }

    errors = outcomes.select { |outcome| outcome.is_a?(Exception) }
    raise errors.first unless errors.empty?

    assert_equal 2, outcomes.count(:success)

    @contribution.reload
    @member.reload

    assert_equal 0, @contribution.outstanding_balance

    # KSh 2,000 was owed. The two payments total KSh 3,000.
    assert_equal 4000, @member.available_credit
  ensure
    threads&.each(&:join)
  end
end
