
class Api::BaseController < ActionController::API
  include ActionController::Cookies
  include SessionManagement

  before_action :authenticate_api_user

  private

  def authenticate_api_user
    Current.session = find_session_by_cookie

    return if Current.user.present?

    render json: {
      error: "Authentication required"
    }, status: :unauthorized
  end
end
