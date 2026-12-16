class Session < ApplicationRecord
  belongs_to :user

  def self.generate_token
    SecureRandom.urlsafe_base64(32)
  end

  def self.digest_token(token)
    Digest::SHA256.hexdigest(token)
  end

  def self.find_by_token(token)
    return if token.blank?

    where("expires_at > ?", Time.current)
      .find_by(token_digest: digest_token(token))
  end
end
