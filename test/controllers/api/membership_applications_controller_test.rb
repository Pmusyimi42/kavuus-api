require "test_helper"

class Api::MembershipApplicationsControllerTest < ActionDispatch::IntegrationTest
    setup do
    get "/api/csrf"

    @csrf_headers = {
      "Origin" => "http://localhost:5173",
      "X-CSRF-Token" => JSON.parse(response.body).fetch("csrf_token")
    }
  end
  test "creates a membership application successfully" do
    assert_difference("MembershipApplication.count", 1) do
      post api_membership_applications_path,
           params: {
             membership_application: {
               full_name: "John Doe",
               phone_number: "0712345678",
               email_address: "john@example.com"
             }
           },
           headers: @csrf_headers,
           as: :json
    end

    assert_response :created

    response_data = JSON.parse(response.body)

    assert_equal "Application submitted successfully", response_data["message"]
    assert_equal "John Doe", response_data.dig("application", "full_name")
    assert_equal "pending", response_data.dig("application", "status")
  end

  test "rejects an application with a missing phone number" do
    assert_no_difference("MembershipApplication.count") do
      post api_membership_applications_path,
          params: {
            membership_application: {
              full_name: "Jane Doe",
              email_address: "jane@example.com"
            }
          },
          headers: @csrf_headers,
          as: :json
    end

    assert_response :unprocessable_entity

    response_data = JSON.parse(response.body)

    assert_includes response_data["errors"], "Phone number can't be blank"
  end

  test "rejects a duplicate pending email address" do
    MembershipApplication.create!(
      full_name: "First Applicant",
      phone_number: "0711111111",
      email_address: "duplicate@example.com"
    )

    assert_no_difference("MembershipApplication.count") do
      post api_membership_applications_path,
          params: {
            membership_application: {
              full_name: "Second Applicant",
              phone_number: "0722222222",
              email_address: "duplicate@example.com"
            }
          },
          headers: @csrf_headers,
          as: :json
    end

    assert_response :unprocessable_entity

    response_data = JSON.parse(response.body)

    assert_includes response_data["errors"], "Email address has already been taken"
  end
  test "normalizes email address before saving" do
    post api_membership_applications_path,
        params: {
          membership_application: {
            full_name: "John Doe",
            phone_number: "0712345678",
            email_address: "  JOHN@EXAMPLE.COM  "
          }
        },
        headers: @csrf_headers,
        as: :json

    assert_response :created

    application = MembershipApplication.find(
      JSON.parse(response.body).dig("application", "id")
    )

    assert_equal "john@example.com", application.email_address
  end
  test "applicant cannot set their own application status" do
    post api_membership_applications_path,
        params: {
          membership_application: {
            full_name: "Mary Doe",
            phone_number: "0712345678",
            email_address: "mary@example.com",
            status: "approved"
          }
        },
        headers: @csrf_headers,
        as: :json

    assert_response :created

    response_data = JSON.parse(response.body)

    assert_equal "pending", response_data.dig("application", "status")
  end

  test "applicant cannot assign approval details" do
    post api_membership_applications_path,
        params: {
          membership_application: {
            full_name: "Peter Doe",
            phone_number: "0712345678",
            email_address: "peter@example.com",
            status: "approved",
            reviewed_by_id: 2,
            reviewed_at: Time.current,
            activated_at: Time.current
          }
        },
        headers: @csrf_headers,
        as: :json

    assert_response :created

    application = MembershipApplication.find(
      JSON.parse(response.body).dig("application", "id")
    )

    assert_equal "pending", application.status
    assert_nil application.reviewed_by_id
    assert_nil application.reviewed_at
    assert_nil application.activated_at
  end
end
