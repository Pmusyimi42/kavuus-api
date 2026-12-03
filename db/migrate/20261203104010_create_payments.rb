class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :member, null: false, foreign_key: true

      t.decimal :amount,
                precision: 10,
                scale: 2,
                null: false

      t.date :payment_date, null: false

      t.string :payment_method, null: false
      t.string :reference_number

      t.string :status, null: false, default: "pending"

      t.datetime :verified_at

      t.references :verified_by,
                   foreign_key: { to_table: :members }

      t.timestamps
    end

    add_index :payments,
              :reference_number,
              unique: true,
              where: "reference_number IS NOT NULL"

    add_index :payments, [ :member_id, :payment_date ]
  end
end
