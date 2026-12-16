
class Api::SessionsController < Api::BaseController
  skip_before_action :authenticate_api_user, only: :create
    rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> {
      render json: {
        error: "Too many login attempts. Try again later."
      }, status: :too_many_requests
    }

  def create
    user = User.authenticate_by(
      params.permit(:email_address, :password)
    )

    unless user
      return render json: {
        error: "Invalid email or password"
      }, status: :unauthorized
    end

    if user.member.nil? || user.member.status == "pending"
      return render json: {
        error: "Invalid email or password"
      }, status: :unauthorized
    end

    start_new_session_for(user)

    render json: {
      user: {
        id: user.id,
        email_address: user.email_address
      }
    }, status: :ok
  end

  def destroy
    terminate_session

    render json: {
      message: "Logged out successfully"
    }, status: :ok
  end
end
