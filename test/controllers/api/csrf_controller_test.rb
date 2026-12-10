require "test_helper"

class Api::CsrfControllerTest < ActionDispatch::IntegrationTest
  test "returns a CSRF token and establishes a session cookie" do
    get "/api/csrf"

    assert_response :success

    response_data = JSON.parse(response.body)

    assert response_data["csrf_token"].present?
    assert_match(
      /_kavuus_api_session=/,
      response.headers["Set-Cookie"]
    )
    assert_match(
      /httponly/i,
      response.headers["Set-Cookie"]
    )
    assert_match(
      /samesite=lax/i,
      response.headers["Set-Cookie"]
    )
  end

  test "rejects login without a CSRF token" do
    user = users(:one)

    post "/api/session",
      params: {
        email_address: user.email_address,
        password: "password"
      },
      headers: {
        "Origin" => "http://localhost:5173"
      },
      as: :json

    assert_response :unprocessable_entity
    assert_nil cookies[:session_id]
    assert_empty user.sessions
  end

  test "rejects login with an invalid CSRF token" do
    user = users(:one)

    post "/api/session",
      params: {
        email_address: user.email_address,
        password: "password"
      },
      headers: {
        "Origin" => "http://localhost:5173",
        "X-CSRF-Token" => "invalid-token"
      },
      as: :json

    assert_response :unprocessable_entity
    assert_nil cookies[:session_id]
    assert_empty user.sessions
  end

  test "allows login with a valid CSRF token and trusted origin" do
    user = users(:one)

    get "/api/csrf"

    assert_response :success

    csrf_token = JSON.parse(response.body)["csrf_token"]

    post "/api/session",
      params: {
        email_address: user.email_address,
        password: "password"
      },
      headers: {
        "Origin" => "http://localhost:5173",
        "X-CSRF-Token" => csrf_token
      },
      as: :json

    assert_response :success
    assert cookies[:session_id].present?
    assert_equal 1, user.sessions.count
  end

  test "rejects login from an untrusted origin" do
    user = users(:one)

    get "/api/csrf"

    csrf_token = JSON.parse(response.body)["csrf_token"]

    post "/api/session",
      params: {
        email_address: user.email_address,
        password: "password"
      },
      headers: {
        "Origin" => "https://malicious.example",
        "X-CSRF-Token" => csrf_token
      },
      as: :json

    assert_response :unprocessable_entity
    assert_nil cookies[:session_id]
    assert_empty user.sessions
  end
end
