class AddTokenDigestAndExpiryToSessions < ActiveRecord::Migration[8.1]
  def up
    # Invalidate all existing sessions.
    execute "DELETE FROM sessions"

    add_column :sessions, :token_digest, :string, null: false
    add_column :sessions, :expires_at, :datetime, null: false

    add_index :sessions, :token_digest, unique: true
  end

  def down
    remove_index :sessions, :token_digest
    remove_column :sessions, :token_digest
    remove_column :sessions, :expires_at
  end
end
