class AddActivatedUserToMembershipApplications < ActiveRecord::Migration[8.1]
  def change
    add_reference :membership_applications,
                  :activated_user,
                  foreign_key: { to_table: :users },
                  index: { unique: true }
  end
end
