class MembershipApplicationReviewService
  def initialize(actor:, application:, decision:)
    @actor = actor
    @application = application
    @decision = decision
  end

  def call
    validate_decision!

    authorize_actor!

    case @decision
    when "approved"
      @application.approve!(reviewer: @actor)
    when "rejected"
      @application.reject!(reviewer: @actor)
    end
  end

  private

  def validate_decision!
    allowed_decisions = %w[approved rejected]

    return if allowed_decisions.include?(@decision)

    raise ArgumentError, "Invalid application review decision"
  end

  def authorize_actor!
    @actor.reload

    return if @actor.can_review_membership_applications?

    raise ArgumentError, "You are not authorized to review membership applications"
  end
end
