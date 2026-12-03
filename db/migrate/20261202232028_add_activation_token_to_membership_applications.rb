class AddActivationTokenToMembershipApplications < ActiveRecord::Migration[8.1]
  def change
    add_column :membership_applications, :activation_token_digest, :string
    add_column :membership_applications, :activation_token_expires_at, :datetime

    add_index :membership_applications,
              :activation_token_digest,
              unique: true
  end
end
