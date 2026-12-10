module SessionManagement
  extend ActiveSupport::Concern

  SESSION_LIFETIME = 30.days

  private

  def find_session_by_cookie
    Session.find_by_token(cookies[:session_id])
  end

  def start_new_session_for(user)
    token = Session.generate_token

    user.sessions.create!(
      token_digest: Session.digest_token(token),
      expires_at: SESSION_LIFETIME.from_now,
      user_agent: request.user_agent,
      ip_address: request.remote_ip
    ).tap do |session|
      Current.session = session

      cookies[:session_id] = {
        value: token,
        expires: session.expires_at,
        httponly: true,
        secure: Rails.env.production?,
        same_site: :lax
      }
    end
  end

  def terminate_session
    Current.session&.destroy!
    cookies.delete(:session_id)
  end
end
