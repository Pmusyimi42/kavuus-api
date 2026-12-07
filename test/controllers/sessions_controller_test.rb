
require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Rails.cache.clear
  end

  test "logs in with valid credentials" do
    assert_difference("Session.count", 1) do
      post session_path, params: {
        email_address: "one@example.com",
        password: "password"
      }
    end

    assert_redirected_to root_url
    assert cookies[:session_id].present?
  end

  test "rejects invalid credentials" do
    assert_no_difference("Session.count") do
      post session_path, params: {
        email_address: "one@example.com",
        password: "wrongpassword"
      }
    end

    assert_redirected_to new_session_path
  end

  test "rejects unknown email addresses" do
    assert_no_difference("Session.count") do
      post session_path, params: {
        email_address: "unknown@example.com",
        password: "password"
      }
    end

    assert_redirected_to new_session_path
  end

  test "logs out an authenticated user" do
    sign_in_as(users(:one))
    session_id = Current.session.id

    delete session_path

    assert_response :see_other
    assert_redirected_to new_session_path
    assert_nil Session.find_by(id: session_id)
    assert_empty cookies[:session_id]
  end

  test "requires authentication to log out" do
    delete session_path

    assert_redirected_to new_session_path
  end

  test "rate limits repeated login attempts" do
    10.times do
      post session_path, params: {
        email_address: "wrong@example.com",
        password: "wrongpassword"
      }

      assert_redirected_to new_session_path
    end

    post session_path, params: {
      email_address: "wrong@example.com",
      password: "wrongpassword"
    }

    assert_redirected_to new_session_path
    assert_equal "Try again later.", flash[:alert]
  end
end
