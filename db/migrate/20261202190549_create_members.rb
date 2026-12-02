
class CreateMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :members do |t|
      t.string :membership_number, null: false
      t.string :full_name, null: false
      t.string :phone_number, null: false
      t.date :date_joined, null: false
      t.string :status, null: false, default: "pending"
      t.references :user, null: false, foreign_key: true, index: { unique: true }

      t.timestamps
    end

    add_index :members, :membership_number, unique: true
  end
end
