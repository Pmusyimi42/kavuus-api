class Api::MembershipApplicationReviewsController < Api::BaseController
  before_action :authorize_application_reviewer!

  def index
    applications = MembershipApplication
                    .where(status: "pending")
                    .order(created_at: :asc)

    render json: {
      applications: applications.map do |application|
        {
          id: application.id,
          full_name: application.full_name,
          phone_number: application.phone_number,
          email_address: application.email_address,
          status: application.status,
          submitted_at: application.created_at
        }
      end
    }
  end

  def create
    application = MembershipApplication.find(params[:id])

    MembershipApplicationReviewService.new(
      actor: Current.user.member,
      application: application,
      decision: params[:decision]
    ).call

    render json: {
      message: "Membership application #{application.status} successfully",
      application: {
        id: application.id,
        full_name: application.full_name,
        status: application.status,
        reviewed_at: application.reviewed_at
      }
    }, status: :ok

  rescue ActiveRecord::RecordNotFound
    render json: {
      error: "Membership application not found"
    }, status: :not_found

  rescue ArgumentError => error
    status = if error.message == "Invalid application review decision"
      :unprocessable_entity
    else
      :forbidden
    end

    render json: {
      error: error.message
    }, status: status

  rescue ActiveRecord::RecordInvalid => error
    render json: {
      error: error.record.errors.full_messages
    }, status: :unprocessable_entity
  end

  private

  def authorize_application_reviewer!
    member = Current.user&.member

    return if member&.can_review_membership_applications?

    render json: {
      error: "You are not authorized to review membership applications"
    }, status: :forbidden
  end
end
