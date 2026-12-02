
class CreateMembershipApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :membership_applications do |t|
      t.string :full_name, null: false
      t.string :phone_number, null: false
      t.string :email_address, null: false
      t.string :status, null: false, default: "pending"

      t.references :approved_by,
                   foreign_key: { to_table: :members },
                   null: true

      t.datetime :approved_at
      t.datetime :activated_at

      t.timestamps
    end

    add_index :membership_applications, :email_address
  end
end
