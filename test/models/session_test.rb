require "test_helper"

class SessionTest < ActiveSupport::TestCase
  test "generates a secure random token" do
    token = Session.generate_token

    assert_equal 43, token.length
    assert_match(/\A[A-Za-z0-9_-]+\z/, token)
    assert_not_equal token, Session.generate_token
  end

  test "stores a digest instead of the raw token" do
    token = Session.generate_token
    session = create_session(token: token)

    assert_equal Session.digest_token(token), session.token_digest
    assert_not_equal token, session.token_digest
    assert_equal 64, session.token_digest.length
  end

  test "finds an unexpired session using its token" do
    token = Session.generate_token
    session = create_session(token: token)

    assert_equal session, Session.find_by_token(token)
  end

  test "rejects invalid and expired tokens" do
    token = Session.generate_token
    session = create_session(token: token)

    assert_nil Session.find_by_token("invalid-token")

    session.update!(expires_at: 1.minute.ago)

    assert_nil Session.find_by_token(token)
  end

  private

  def create_session(token:)
    user = User.create!(
      email_address: "session-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    user.sessions.create!(
      token_digest: Session.digest_token(token),
      expires_at: 30.days.from_now
    )
  end
end
