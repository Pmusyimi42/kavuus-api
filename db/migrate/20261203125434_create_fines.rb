class CreateFines < ActiveRecord::Migration[8.1]
  def change
    create_table :fines do |t|
      t.references :member, null: false, foreign_key: true

      t.references :monthly_contribution,
                   null: false,
                   foreign_key: true

      t.decimal :amount,
                precision: 10,
                scale: 2,
                null: false

      t.date :assessed_on, null: false

      t.timestamps
    end

    add_index :fines,
              [ :monthly_contribution_id, :assessed_on ],
              unique: true,
              name: "index_fines_on_contribution_and_assessment_date"
  end
end
