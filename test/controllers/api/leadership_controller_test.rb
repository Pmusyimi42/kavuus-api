
require "test_helper"

class Api::LeadershipControllerTest < ActionDispatch::IntegrationTest
  setup do
    get "/api/csrf"

    @csrf_headers = {
      "Origin" => "http://localhost:5173",
      "X-CSRF-Token" => JSON.parse(response.body).fetch("csrf_token")
    }
  end
  test "rejects viewing leadership without authentication" do
    get "/api/leadership", as: :json

    assert_response :unauthorized
  end

  test "allows an authenticated ordinary member to view leadership" do
    member = create_member

    sign_in_as(member.user)

    get "/api/leadership", as: :json

    assert_response :success
  end


  test "forbids suspended members from viewing leadership information" do
    member = create_member
    member.update!(status: "suspended")
    sign_in_as(member.user)

    get "/api/leadership", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]

    get "/api/leadership/appointments/history", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]
  end

  test "forbids exited members from viewing leadership information" do
    member = create_member
    member.update!(status: "exited")
    sign_in_as(member.user)

    get "/api/leadership", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]

    get "/api/leadership/appointments/history", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]
  end

  test "forbids pending members from viewing leadership information" do
    member = create_member
    member.update!(status: "pending")
    sign_in_as(member.user)

    get "/api/leadership", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]

    get "/api/leadership/appointments/history", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]
  end

  test "forbids users without a member record from viewing leadership information" do
    user = User.create!(
      email_address: "no-leadership-member@example.com",
      password: "password123"
    )
    sign_in_as(user)

    get "/api/leadership", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]

    get "/api/leadership/appointments/history", as: :json
    assert_response :forbidden
    assert_equal "Active membership is required", JSON.parse(response.body)["error"]
  end


  test "returns all four leadership positions and their current holders" do
    viewer = create_member
    chairperson = create_member
    treasurer = create_member

    appoint(chairperson, "chairperson")
    appoint(treasurer, "treasurer")

    sign_in_as(viewer.user)

    get "/api/leadership", as: :json

    assert_response :success

    response_data = JSON.parse(response.body)
    leadership = response_data["leadership"]

    assert_equal %w[
      chairperson
      vice_chairperson
      treasurer
      secretary
    ], leadership.keys

    assert_equal chairperson.full_name,
                leadership["chairperson"]["member"]["full_name"]

    assert_equal chairperson.membership_number,
                leadership["chairperson"]["member"]["membership_number"]

    assert_nil leadership["vice_chairperson"]["member"]

    assert_equal treasurer.full_name,
                leadership["treasurer"]["member"]["full_name"]

    assert_nil leadership["secretary"]["member"]
  end

  test "rejects appointing a leader without authentication" do
    post "/api/leadership/appointments",
        params: {
          member_id: 1,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :unauthorized
  end

  test "forbids an ordinary member from appointing a leader" do
    member = create_member
    proposed_appointee = create_member

    sign_in_as(member.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :forbidden
  end


  test "allows the active Chairperson to appoint an active member" do
    chairperson = create_member
    proposed_appointee = create_member

    appoint(chairperson, "chairperson")
    sign_in_as(chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :created

    response_data = JSON.parse(response.body)

    assert_equal "treasurer",
                response_data["appointment"]["position"]

    assert_equal proposed_appointee.full_name,
                response_data["appointment"]["member"]["full_name"]

    assert LeadershipAppointment.exists?(
      member: proposed_appointee,
      position: "treasurer",
      end_date: nil
    )
  end


  test "replaces an existing office holder and preserves appointment history" do
    chairperson = create_member
    outgoing_treasurer = create_member
    incoming_treasurer = create_member

    appoint(chairperson, "chairperson")
    old_appointment = appoint(outgoing_treasurer, "treasurer")

    sign_in_as(chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: incoming_treasurer.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :created

    old_appointment.reload

    assert_equal Date.current, old_appointment.end_date

    assert LeadershipAppointment.exists?(
      member: incoming_treasurer,
      position: "treasurer",
      end_date: nil
    )

    assert_equal 2,
                LeadershipAppointment.where(position: "treasurer").count
  end

  test "forbids the Vice Chairperson from appointing a leader" do
    vice_chairperson = create_member
    proposed_appointee = create_member

    appoint(vice_chairperson, "vice_chairperson")
    sign_in_as(vice_chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :forbidden

    assert_not LeadershipAppointment.exists?(
      member: proposed_appointee,
      position: "treasurer",
      end_date: nil
    )
  end

  test "rejects appointing a suspended member" do
    chairperson = create_member
    proposed_appointee = create_member

    appoint(chairperson, "chairperson")
    proposed_appointee.update!(status: "suspended")

    sign_in_as(chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :unprocessable_entity

    assert_not LeadershipAppointment.exists?(
      member: proposed_appointee,
      position: "treasurer",
      end_date: nil
    )
  end

  test "rejects appointing a member who already holds an active office" do
    chairperson = create_member
    proposed_appointee = create_member

    appoint(chairperson, "chairperson")
    appoint(proposed_appointee, "treasurer")

    sign_in_as(chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "secretary"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :unprocessable_entity

    assert_not LeadershipAppointment.exists?(
      member: proposed_appointee,
      position: "secretary",
      end_date: nil
    )
  end

  test "rejects an invalid leadership position" do
    chairperson = create_member
    proposed_appointee = create_member

    appoint(chairperson, "chairperson")
    sign_in_as(chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "ordinary_member"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :unprocessable_entity

    assert_not LeadershipAppointment.exists?(
      member: proposed_appointee,
      end_date: nil
    )
  end

  test "returns not found when the proposed member does not exist" do
    chairperson = create_member
    appoint(chairperson, "chairperson")

    sign_in_as(chairperson.user)

    nonexistent_member_id = Member.maximum(:id).to_i + 1

    post "/api/leadership/appointments",
        params: {
          member_id: nonexistent_member_id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :not_found

    response_data = JSON.parse(response.body)
    assert_equal "Member not found", response_data["error"]
  end

  test "rejects viewing leadership appointment history without authentication" do
    get "/api/leadership/appointments/history", as: :json

    assert_response :unauthorized
  end

  test "returns current and former leadership appointments" do
    viewer = create_member
    chairperson = create_member
    outgoing_treasurer = create_member
    incoming_treasurer = create_member

    appoint(chairperson, "chairperson")
    old_appointment = appoint(outgoing_treasurer, "treasurer")
    old_appointment.update!(end_date: Date.current)

    new_appointment = appoint(incoming_treasurer, "treasurer")

    sign_in_as(viewer.user)

    get "/api/leadership/appointments/history", as: :json

    assert_response :success

    response_data = JSON.parse(response.body)
    appointments = response_data["appointments"]

    old_record = appointments.find do |record|
      record["id"] == old_appointment.id
    end

    new_record = appointments.find do |record|
      record["id"] == new_appointment.id
    end

    assert_not_nil old_record
    assert_equal "treasurer", old_record["position"]
    assert_equal outgoing_treasurer.full_name,
                old_record["member"]["full_name"]
    assert_equal Date.current.to_s, old_record["end_date"]

    assert_not_nil new_record
    assert_equal "treasurer", new_record["position"]
    assert_equal incoming_treasurer.full_name,
                new_record["member"]["full_name"]
    assert_nil new_record["end_date"]
  end

  test "forbids a former Chairperson from appointing a leader" do
    former_chairperson = create_member
    proposed_appointee = create_member

    old_appointment = appoint(former_chairperson, "chairperson")
    old_appointment.update!(end_date: Date.current)

    sign_in_as(former_chairperson.user)

    post "/api/leadership/appointments",
        params: {
          member_id: proposed_appointee.id,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :forbidden

    assert_not LeadershipAppointment.exists?(
      member: proposed_appointee,
      position: "treasurer",
      end_date: nil
    )
  end

  test "forbids an authenticated user without a member from appointing a leader" do
    user = User.create!(
      email_address: "no-member@example.com",
      password: "password123"
    )

    sign_in_as(user)

    post "/api/leadership/appointments",
        params: {
          member_id: 1,
          position: "treasurer"
        },
        headers: @csrf_headers,
        as: :json

    assert_response :forbidden

    response_data = JSON.parse(response.body)
    assert_equal "An active membership is required", response_data["error"]
  end
  private

  def create_member
    user = User.create!(
      email_address: "leadership-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )

    Member.create!(
      user: user,
      full_name: "Test Member",
      phone_number: "07#{SecureRandom.random_number(10_000_000).to_s.rjust(8, '0')}",
      date_joined: Date.current,
      status: "active"
    )
  end

  def appoint(member, position)
    LeadershipAppointment.create!(
      member: member,
      position: position
    )
  end
end
