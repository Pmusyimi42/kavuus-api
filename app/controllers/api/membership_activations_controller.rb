class Api::MembershipActivationsController < ActionController::API
  def create
    token = params[:token]

    if token.blank?
      return render json: {
        error: "Activation token is required"
      }, status: :unprocessable_entity
    end

    token_digest = ActiveSupport::Digest.hexdigest(token)

    application = MembershipApplication.find_by(
      activation_token_digest: token_digest
    )

    unless application
      return render json: {
        error: "Activation link is invalid or expired"
      }, status: :unprocessable_entity
    end

    member = application.activate_account!(
      raw_token: token,
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )

    render json: {
      message: "Account activated successfully",
      member: {
        membership_number: member.membership_number,
        full_name: member.full_name,
        status: member.status
      }
    }, status: :created

  rescue ActiveRecord::RecordInvalid => e
    render json: {
      errors: e.record.errors.full_messages
    }, status: :unprocessable_entity
  end
end
