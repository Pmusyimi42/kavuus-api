require "test_helper"

class Api::MembershipApplicationReviewsControllerTest < ActionDispatch::IntegrationTest
  setup do
    get "/api/csrf"

    @csrf_headers = {
      "Origin" => "http://localhost:5173",
      "X-CSRF-Token" => JSON.parse(response.body).fetch("csrf_token")
    }
  end
  test "rejects listing applications without authentication" do
    get "/api/membership_applications", as: :json

    assert_response :unauthorized
  end

  test "allows the Chairperson to list pending applications" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    application = create_application

    sign_in_as(chairperson.user)

    get "/api/membership_applications", as: :json

    assert_response :success

    response_data = JSON.parse(response.body)

    application_ids = response_data["applications"].map { |item| item["id"] }

    assert_includes application_ids, application.id
    assert_equal 3, application_ids.length
    assert response_data["applications"].all? do |item|
      item["status"] == "pending"
    end
  end

  test "allows the Vice Chairperson to list pending applications" do
    vice_chairperson = create_member
    appoint(vice_chairperson, "vice_chairperson")

    application = create_application

    sign_in_as(vice_chairperson.user)

    get "/api/membership_applications", as: :json

    assert_response :success

    response_data = JSON.parse(response.body)

    application_ids = response_data["applications"].map { |item| item["id"] }

    assert_includes application_ids, application.id
  end

  test "forbids the Treasurer from listing membership applications" do
    treasurer = create_member
    appoint(treasurer, "treasurer")

    sign_in_as(treasurer.user)

    get "/api/membership_applications", as: :json

    assert_response :forbidden
  end

  test "forbids the Secretary from listing membership applications" do
    secretary = create_member
    appoint(secretary, "secretary")

    sign_in_as(secretary.user)

    get "/api/membership_applications", as: :json

    assert_response :forbidden
  end

  test "forbids a suspended former Chairperson from listing membership applications" do
    chairperson = create_member
    appointment = appoint(chairperson, "chairperson")

    chairperson.update!(status: "suspended")
    appointment.update!(end_date: Date.current)

    sign_in_as(chairperson.user)

    get "/api/membership_applications", as: :json

    assert_response :forbidden
  end

  test "forbids a former Chairperson from listing membership applications" do
    chairperson = create_member
    appointment = appoint(chairperson, "chairperson")

    appointment.update!(end_date: Date.current)

    sign_in_as(chairperson.user)

    get "/api/membership_applications", as: :json

    assert_response :forbidden
  end

  test "allows the Chairperson to approve a membership application" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    application = create_application

    sign_in_as(chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "approved" },
        headers: @csrf_headers,
        as: :json

    assert_response :success

    application.reload

    assert_equal "approved", application.status
    assert_equal chairperson.id, application.reviewed_by_id
    assert_not_nil application.reviewed_at
  end

  test "allows the Vice Chairperson to reject a membership application" do
    vice_chairperson = create_member
    appoint(vice_chairperson, "vice_chairperson")

    application = create_application

    sign_in_as(vice_chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "rejected" },
        headers: @csrf_headers,
        as: :json

    assert_response :success

    application.reload

    assert_equal "rejected", application.status
    assert_equal vice_chairperson.id, application.reviewed_by_id
    assert_not_nil application.reviewed_at
  end

  test "rejects an invalid membership application review decision" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    application = create_application

    sign_in_as(chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "pending" },
        headers: @csrf_headers,
        as: :json

    assert_response :unprocessable_entity

    application.reload
    assert_equal "pending", application.status
    assert_nil application.reviewed_by_id
    assert_nil application.reviewed_at
  end

  test "forbids the Treasurer from approving a membership application" do
    treasurer = create_member
    appoint(treasurer, "treasurer")

    application = create_application

    sign_in_as(treasurer.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "approved" },
        headers: @csrf_headers,
        as: :json

    assert_response :forbidden

    application.reload
    assert_equal "pending", application.status
    assert_nil application.reviewed_by_id
    assert_nil application.reviewed_at
  end

  test "returns not found when reviewing a nonexistent application" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    sign_in_as(chairperson.user)

    post "/api/membership_applications/999999/review",
        params: { decision: "approved" },
        headers: @csrf_headers,
        as: :json

    assert_response :not_found

    response_data = JSON.parse(response.body)
    assert_equal "Membership application not found", response_data["error"]
  end

  test "prevents reviewing an already approved application" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    application = create_application
    application.approve!(reviewer: chairperson)

    sign_in_as(chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "rejected" },
        headers: @csrf_headers,
        as: :json

    assert_response :unprocessable_entity

    application.reload

    assert_equal "approved", application.status
    assert_equal chairperson.id, application.reviewed_by_id
  end

  test "forbids an ordinary active member from listing membership applications" do
    member = create_member

    sign_in_as(member.user)

    get "/api/membership_applications", as: :json

    assert_response :forbidden
  end

  test "allows the Vice Chairperson to approve a membership application" do
    vice_chairperson = create_member
    appoint(vice_chairperson, "vice_chairperson")

    application = create_application

    sign_in_as(vice_chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "approved" },
        headers: @csrf_headers,
        as: :json

    assert_response :success

    application.reload

    assert_equal "approved", application.status
    assert_equal vice_chairperson.id, application.reviewed_by_id
    assert_not_nil application.reviewed_at
  end

  test "allows the Chairperson to reject a membership application" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    application = create_application

    sign_in_as(chairperson.user)

    post "/api/membership_applications/#{application.id}/review",
        params: { decision: "rejected" },
        headers: @csrf_headers,
        as: :json

    assert_response :success

    application.reload

    assert_equal "rejected", application.status
    assert_equal chairperson.id, application.reviewed_by_id
    assert_not_nil application.reviewed_at
  end

  private

  def create_member(status: "active")
    user = User.create!(
      email_address: "reviewer-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )

    Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: status
    )
  end

  def appoint(member, position)
    LeadershipAppointment.create!(
      member: member,
      position: position
    )
  end

  def create_application
    MembershipApplication.create!(
      full_name: "New Applicant",
      phone_number: "0712345678",
      email_address: "applicant-#{SecureRandom.hex(4)}@example.com"
    )
  end
end
