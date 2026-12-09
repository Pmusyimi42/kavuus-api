
class RenameApprovalFieldsOnMembershipApplications < ActiveRecord::Migration[8.1]
  def change
    rename_column :membership_applications, :approved_by_id, :reviewed_by_id
    rename_column :membership_applications, :approved_at, :reviewed_at
  end
end
