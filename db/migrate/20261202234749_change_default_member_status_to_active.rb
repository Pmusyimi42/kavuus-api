class ChangeDefaultMemberStatusToActive < ActiveRecord::Migration[8.1]
  def change
    change_column_default :members, :status, from: "pending", to: "active"
  end
end
