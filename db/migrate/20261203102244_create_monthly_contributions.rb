class CreateMonthlyContributions < ActiveRecord::Migration[8.1]
  def change
    create_table :monthly_contributions do |t|
      t.references :member, null: false, foreign_key: true

      t.date :contribution_month, null: false
      t.decimal :amount_due, precision: 10, scale: 2,
                             null: false, default: 2000.00

      t.timestamps
    end

    add_index :monthly_contributions,
              [ :member_id, :contribution_month ],
              unique: true,
              name: "index_monthly_contributions_on_member_and_month"
  end
end
