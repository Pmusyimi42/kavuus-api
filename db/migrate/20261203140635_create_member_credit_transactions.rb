class CreateMemberCreditTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :member_credit_transactions do |t|
      t.references :member, null: false, foreign_key: true

      t.string :transaction_type, null: false

      t.decimal :amount,
                precision: 10,
                scale: 2,
                null: false

      t.date :transaction_date, null: false

      t.string :description

      t.references :payment,
                   foreign_key: true

      t.references :monthly_contribution,
                   foreign_key: true

      t.references :fine,
             foreign_key: true

      t.timestamps
    end

    add_check_constraint :member_credit_transactions,
                         "amount > 0",
                         name: "member_credit_transactions_amount_positive"

    add_check_constraint :member_credit_transactions,
                         "transaction_type IN ('credit', 'debit')",
                         name: "member_credit_transactions_valid_type"

    add_index :member_credit_transactions,
              [ :member_id, :transaction_date ]

    add_check_constraint :member_credit_transactions,
                     "(transaction_type = 'credit' AND payment_id IS NOT NULL AND monthly_contribution_id IS NULL AND fine_id IS NULL) OR (transaction_type = 'debit' AND payment_id IS NULL AND ((monthly_contribution_id IS NOT NULL AND fine_id IS NULL) OR (monthly_contribution_id IS NULL AND fine_id IS NOT NULL)))",
                     name: "member_credit_transactions_valid_relationships"

    add_index :member_credit_transactions,
              [ :payment_id, :member_id ],
              unique: true,
              where: "transaction_type = 'credit'",
              name: "idx_unique_payment_credit_member"
  end
end
