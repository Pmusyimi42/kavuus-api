require "test_helper"

class Api::MembershipActivationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    user = User.create!(
      email_address: "chairman-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )

     @reviewer = Member.create!(
      membership_number: "CHAIR-#{SecureRandom.hex(4)}",
      full_name: "Test Chairman",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: "active",
      user: user
    )

    @application = create_approved_application
    @token = @application.generate_activation_token!
    get "/api/csrf"

    @csrf_headers = {
      "Origin" => "http://localhost:5173",
      "X-CSRF-Token" => JSON.parse(response.body).fetch("csrf_token")
    }
  end

  test "successfully activates an approved application" do
    post api_membership_activations_path,
         params: {
           token: @token,
           password: "SecurePassword123!",
           password_confirmation: "SecurePassword123!"
         },
         headers: @csrf_headers,
         as: :json

    assert_response :created

    response_data = JSON.parse(response.body)

    assert_equal "Account activated successfully", response_data["message"]
    assert_match(/\AKAV-\d{4,}\z/, response_data.dig("member", "membership_number"))
    assert_equal "active", response_data.dig("member", "status")

    assert User.exists?(email_address: @application.email_address)
    assert @application.reload.activated_at.present?
  end

  test "rejects a request without an activation token" do
    post api_membership_activations_path,
         params: {
           password: "SecurePassword123!",
           password_confirmation: "SecurePassword123!"
         },
         headers: @csrf_headers,
         as: :json

    assert_response :unprocessable_entity
    assert_equal "Activation token is required",
                 JSON.parse(response.body)["error"]
  end

  test "rejects an invalid activation token" do
    post api_membership_activations_path,
         params: {
           token: "wrong-token",
           password: "SecurePassword123!",
           password_confirmation: "SecurePassword123!"
         },
         headers: @csrf_headers,
         as: :json

    assert_response :unprocessable_entity
    assert_equal "Activation link is invalid or expired",
                 JSON.parse(response.body)["error"]
  end

  test "rejects mismatched password confirmation" do
    post api_membership_activations_path,
         params: {
           token: @token,
           password: "SecurePassword123!",
           password_confirmation: "DifferentPassword123!"
         },
         headers: @csrf_headers,
         as: :json

    assert_response :unprocessable_entity

    assert_equal 0, User.where(email_address: @application.email_address).count
    assert_nil @application.reload.activated_at
  end

  test "does not allow an activation token to be reused" do
    activation_params = {
      token: @token,
      password: "SecurePassword123!",
      password_confirmation: "SecurePassword123!"
    }

    post api_membership_activations_path,
         params: activation_params,
         headers: @csrf_headers,
         as: :json

    assert_response :created

    post api_membership_activations_path,
         params: activation_params,
         headers: @csrf_headers,
         as: :json

    assert_response :unprocessable_entity

    assert_equal 1, User.where(email_address: @application.email_address).count
  end

  private

  def create_approved_application
    MembershipApplication.create!(
      full_name: "Test Applicant",
      phone_number: "0712345690",
      email_address: "applicant-#{SecureRandom.hex(4)}@example.com",
      status: "approved",
      reviewer: @reviewer
    )
  end
end
