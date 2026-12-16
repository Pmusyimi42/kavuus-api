
require "test_helper"

class MembershipApplicationTest < ActiveSupport::TestCase
  setup do
    user = User.create!(
      email_address: "reviewer-#{SecureRandom.hex(4)}@example.com",
      password: "password123"
    )

    @reviewer = Member.create!(
      membership_number: "TEST-#{SecureRandom.hex(4)}",
      full_name: "Test Chairman",
      phone_number: "0712345678",
      date_joined: Date.current,
      status: "active",
      user: user
    )
  end

  test "generates an activation token for an approved application" do
    application = create_application(status: "approved")

    token = application.generate_activation_token!

    assert token.present?
    assert_equal 43, token.length
    assert application.activation_token_digest.present?
    assert application.activation_token_expires_at.present?
    assert_not_equal token, application.activation_token_digest
  end

  test "accepts the correct activation token" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    assert application.activation_token_valid?(token)
  end

  test "rejects an incorrect activation token" do
    application = create_application(status: "approved")
    application.generate_activation_token!

    assert_not application.activation_token_valid?("wrong-token")
  end

  test "rejects a blank activation token" do
    application = create_application(status: "approved")
    application.generate_activation_token!

    assert_not application.activation_token_valid?("")
  end

  test "rejects an expired activation token" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    application.update_column(
      :activation_token_expires_at,
      1.minute.ago
    )

    assert_not application.activation_token_valid?(token)
  end

  test "does not generate a token for a pending application" do
    application = create_application(status: "pending")

    assert_raises(ActiveRecord::RecordInvalid) do
      application.generate_activation_token!
    end
  end

  test "does not generate another token after activation" do
    application = create_application(status: "approved")
    application.update_column(:activated_at, Time.current)

    assert_raises(ActiveRecord::RecordInvalid) do
      application.generate_activation_token!
    end
  end

  test "rejects a token after account activation" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    application.update_column(:activated_at, Time.current)

    assert_not application.activation_token_valid?(token)
  end

  test "successfully activates an approved application" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    member = application.activate_account!(
      raw_token: token,
      password: "SecurePassword123!",
      password_confirmation: "SecurePassword123!"
    )

    assert_equal "active", member.status
    assert_match(/\AKAV-\d{4,}\z/, member.membership_number)

    user = User.find_by(email_address: application.email_address)

    assert user.present?
    assert_equal user.id, member.user_id
    assert_equal user.id, application.reload.activated_user_id
    assert application.activated_at.present?
    assert_nil application.activation_token_digest
    assert_nil application.activation_token_expires_at
  end

  test "does not activate an application with an incorrect password confirmation" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    assert_raises(ActiveRecord::RecordInvalid) do
      application.activate_account!(
        raw_token: token,
        password: "SecurePassword123!",
        password_confirmation: "DifferentPassword123!"
      )
    end

    assert_equal 0, User.where(email_address: application.email_address).count
    assert_nil application.reload.activated_at
  end

  test "does not activate an application with an invalid token" do
    application = create_application(status: "approved")
    application.generate_activation_token!

    assert_raises(ActiveRecord::RecordInvalid) do
      application.activate_account!(
        raw_token: "wrong-token",
        password: "SecurePassword123!",
        password_confirmation: "SecurePassword123!"
      )
    end

    assert_equal 0, User.where(email_address: application.email_address).count
    assert_nil application.reload.activated_at
  end

  test "does not activate an application twice" do
    application = create_application(status: "approved")
    token = application.generate_activation_token!

    application.activate_account!(
      raw_token: token,
      password: "SecurePassword123!",
      password_confirmation: "SecurePassword123!"
    )

    assert_raises(ActiveRecord::RecordInvalid) do
      application.reload.activate_account!(
        raw_token: token,
        password: "SecurePassword123!",
        password_confirmation: "SecurePassword123!"
      )
    end

    assert_equal 1, User.where(email_address: application.email_address).count
  end


  test "approves a pending application and records the reviewer" do
    application = create_application(status: "pending")

    application.approve!(reviewer: @reviewer)

    assert_equal "approved", application.status
    assert_equal @reviewer, application.reviewer
    assert_not_nil application.reviewed_at
  end

  test "rejects a pending application and records the reviewer" do
    application = create_application(status: "pending")

    application.reject!(reviewer: @reviewer)

    assert_equal "rejected", application.status
    assert_equal @reviewer, application.reviewer
    assert_not_nil application.reviewed_at
  end

  test "does not approve an already reviewed application" do
    application = create_application(status: "approved")

    assert_raises(ActiveRecord::RecordInvalid) do
      application.approve!(reviewer: @reviewer)
    end
  end

  test "does not reject an already reviewed application" do
    application = create_application(status: "rejected")

    assert_raises(ActiveRecord::RecordInvalid) do
      application.reject!(reviewer: @reviewer)
    end
  end

  test "does not review an application without a reviewer" do
    application = create_application(status: "pending")

    assert_raises(ActiveRecord::RecordInvalid) do
      application.approve!(reviewer: nil)
    end
  end


  private

  def create_application(status:)
    MembershipApplication.create!(
      full_name: "Test Applicant",
      phone_number: "0712345690",
      email_address: "applicant-#{SecureRandom.hex(4)}@example.com",
      status: status,
      reviewer: status == "pending" ? nil : @reviewer
    )
  end
end
