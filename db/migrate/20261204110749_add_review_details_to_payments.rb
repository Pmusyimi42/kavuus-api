class AddReviewDetailsToPayments < ActiveRecord::Migration[8.1]
  def change
    add_reference :payments,
                  :reviewed_by,
                  foreign_key: { to_table: :members }

    add_column :payments, :reviewed_at, :datetime
  end
end
