module SessionTestHelper
  def sign_in_as(user)
    token = Session.generate_token

    Current.session = user.sessions.create!(
      token_digest: Session.digest_token(token),
      expires_at: 30.days.from_now
    )

    cookies[:session_id] = token
  end

  def sign_out
    Current.session&.destroy!
    Current.session = nil
    cookies.delete(:session_id)
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include SessionTestHelper
end
