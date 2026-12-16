class CreatePaymentAllocations < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_allocations do |t|
      t.references :payment, null: false, foreign_key: true

      t.references :allocatable,
                   polymorphic: true,
                   null: false

      t.decimal :amount,
                precision: 10,
                scale: 2,
                null: false

      t.timestamps
    end
  end
end
