
require "test_helper"

class Api::SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Rails.cache.clear
  end
  test "logs in with valid credentials" do
    user = users(:one)

    post "/api/session",
      params: {
        email_address: user.email_address,
        password: "password"
      },
      as: :json

    assert_response :success

    response_data = JSON.parse(response.body)

    assert_equal user.id, response_data["user"]["id"]
    assert cookies[:session_id]
  end

  test "rejects invalid credentials" do
    post "/api/session",
      params: {
        email_address: "one@example.com",
        password: "wrong"
      },
      as: :json

    assert_response :unauthorized
    assert_nil cookies[:session_id]
  end

  test "rejects unknown email addresses" do
    post "/api/session",
      params: {
        email_address: "unknown@example.com",
        password: "password"
      },
      as: :json

    assert_response :unauthorized
    assert_nil cookies[:session_id]
  end

  test "logs out an authenticated user" do
    user = users(:one)
    sign_in_as(user)

    session_id = Current.session.id

    delete "/api/session", as: :json

    assert_response :success

    response_data = JSON.parse(response.body)

    assert_equal "Logged out successfully", response_data["message"]
    assert_nil Session.find_by(id: session_id)
    assert_empty cookies[:session_id]
  end

  test "rejects logout without authentication" do
    delete "/api/session", as: :json

    assert_response :unauthorized
  end

  test "rate limits repeated login attempts" do
    10.times do
      post "/api/session",
        params: {
          email_address: "wrong@example.com",
          password: "wrongpassword"
        },
        as: :json

      assert_response :unauthorized
    end

    post "/api/session",
      params: {
        email_address: "wrong@example.com",
        password: "wrongpassword"
      },
      as: :json

    assert_response :too_many_requests

    response_data = JSON.parse(response.body)

    assert_equal(
      "Too many login attempts. Try again later.",
      response_data["error"]
    )
  end
end
