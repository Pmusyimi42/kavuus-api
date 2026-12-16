class Api::BaseController < ActionController::API
  include ActionController::Cookies
  include ActionController::RequestForgeryProtection
  include SessionManagement

  CSRF_ALLOWED_ORIGINS = %w[
    https://app.kavuus.co.ke
    http://localhost:5173
  ].freeze

  protect_from_forgery with: :exception, prepend: true

  before_action :authenticate_api_user

  private

  def valid_request_origin?
    origin = request.origin

    origin.present? &&
      (
        origin == request.base_url ||
        CSRF_ALLOWED_ORIGINS.include?(origin)
      )
  end

  def authenticate_api_user
    Current.session = find_session_by_cookie

    return if Current.user.present?

    render json: {
      error: "Authentication required"
    }, status: :unauthorized
  end

  def require_active_member
    member = Current.user&.member

    return if member&.status == "active"

    render json: {
      error: "Active membership is required"
    }, status: :forbidden
  end
end
