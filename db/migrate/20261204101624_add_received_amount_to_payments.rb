class AddReceivedAmountToPayments < ActiveRecord::Migration[8.1]
  def change
    add_column :payments,
               :received_amount,
               :decimal,
               precision: 10,
               scale: 2
  end
end
