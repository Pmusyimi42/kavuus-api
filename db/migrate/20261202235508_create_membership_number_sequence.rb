class CreateMembershipNumberSequence < ActiveRecord::Migration[8.1]
  def up
    execute "CREATE SEQUENCE membership_number_seq START WITH 1 INCREMENT BY 1"
  end

  def down
    execute "DROP SEQUENCE membership_number_seq"
  end
end
