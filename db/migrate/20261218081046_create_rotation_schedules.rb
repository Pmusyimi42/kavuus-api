class CreateRotationSchedules < ActiveRecord::Migration[8.1]
  def change
    create_table :rotation_schedules do |t|
      t.decimal :dispatch_amount, precision: 10, scale: 2, null: false
      t.string :status, null: false, default: "preparing"

      t.datetime :started_at
      t.references :started_by,
                   foreign_key: { to_table: :members }

      t.datetime :completed_at
      t.references :completed_by,
                   foreign_key: { to_table: :members }

      t.datetime :cancelled_at
      t.references :cancelled_by,
                   foreign_key: { to_table: :members }

      t.text :cancellation_reason

      t.timestamps

      t.check_constraint "dispatch_amount > 0",
                         name: "rotation_schedules_amount_positive"

      t.check_constraint(
        "status IN ('preparing', 'active', 'completed', 'cancelled')",
        name: "rotation_schedules_valid_status"
      )

      t.check_constraint(
        <<~SQL.squish,
          (
            status = 'preparing'
            AND started_at IS NULL
            AND started_by_id IS NULL
            AND completed_at IS NULL
            AND completed_by_id IS NULL
            AND cancelled_at IS NULL
            AND cancelled_by_id IS NULL
            AND cancellation_reason IS NULL
          )
          OR
          (
            status = 'active'
            AND started_at IS NOT NULL
            AND started_by_id IS NOT NULL
            AND completed_at IS NULL
            AND completed_by_id IS NULL
            AND cancelled_at IS NULL
            AND cancelled_by_id IS NULL
            AND cancellation_reason IS NULL
          )
          OR
          (
            status = 'completed'
            AND started_at IS NOT NULL
            AND started_by_id IS NOT NULL
            AND completed_at IS NOT NULL
            AND completed_by_id IS NOT NULL
            AND cancelled_at IS NULL
            AND cancelled_by_id IS NULL
            AND cancellation_reason IS NULL
          )
          OR
          (
            status = 'cancelled'
            AND started_at IS NULL
            AND started_by_id IS NULL
            AND completed_at IS NULL
            AND completed_by_id IS NULL
            AND cancelled_at IS NOT NULL
            AND cancelled_by_id IS NOT NULL
            AND cancellation_reason IS NOT NULL
            AND length(trim(cancellation_reason)) > 0
          )
        SQL
        name: "rotation_schedules_valid_lifecycle"
      )
    end

    add_index :rotation_schedules,
          :status,
          unique: true,
          where: "status = 'active'",
          name: "index_one_active_rotation"

    add_index :rotation_schedules,
              :status,
              unique: true,
              where: "status = 'preparing'",
              name: "index_one_preparing_rotation"
  end
end
