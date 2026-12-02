class AddUniqueIndexToMembershipApplicationsEmailAddress < ActiveRecord::Migration[8.1]
  def change
    add_index :membership_applications,
              :email_address,
              unique: true,
              where: "status IN ('pending', 'approved')",
              name: "index_active_membership_applications_on_email"
  end
end
