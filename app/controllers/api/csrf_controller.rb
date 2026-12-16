class Api::CsrfController < Api::BaseController
  skip_before_action :authenticate_api_user

  def show
    render json: {
      csrf_token: form_authenticity_token
    }, status: :ok
  end
end
