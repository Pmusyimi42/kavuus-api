class AddPaymentDistributionToPaymentAllocations < ActiveRecord::Migration[8.1]
  def change
    add_reference :payment_allocations, :payment_distribution, null: false, foreign_key: true
  end
end
