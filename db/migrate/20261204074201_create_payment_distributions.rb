class CreatePaymentDistributions < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_distributions do |t|
      t.references :payment, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true

      t.decimal :amount,
                precision: 10,
                scale: 2,
                null: false

      t.timestamps
    end

    add_index :payment_distributions,
              [ :payment_id, :member_id ],
              unique: true

    add_check_constraint :payment_distributions,
                         "amount > 0",
                         name: "payment_distributions_amount_positive"
  end
end
