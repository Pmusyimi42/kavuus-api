class Api::MembershipApplicationsController < ActionController::API
  def create
    application = MembershipApplication.new(application_params)

    if application.save
      render json: {
        message: "Application submitted successfully",
        application: {
          id: application.id,
          full_name: application.full_name,
          status: application.status
        }
      }, status: :created
    else
      render json: {
        errors: application.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  def application_params
    params.require(:membership_application).permit(
      :full_name,
      :phone_number,
      :email_address
    )
  end
end
