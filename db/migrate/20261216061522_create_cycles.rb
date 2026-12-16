class CreateCycles < ActiveRecord::Migration[8.1]
  def change
    create_table :cycles do |t|
      t.integer :cycle_number, null: false
      t.date :contribution_starts_on, null: false
      t.date :contribution_ends_on, null: false
      t.date :dispatch_due_on, null: false

      t.timestamps
    end

    add_check_constraint :cycles,
      "cycle_number > 0",
      name: "cycles_number_positive"

    # Dispatch dates must follow the original 6 May 2026 anchor.
    add_check_constraint :cycles,
      "dispatch_due_on = (DATE '2026-05-06' + ((cycle_number - 1) * INTERVAL '4 months'))::date",
      name: "cycles_dispatch_matches_anchor"

    # Contribution period starts exactly four months before dispatch.
    add_check_constraint :cycles,
      "contribution_starts_on = (dispatch_due_on - INTERVAL '4 months')::date",
      name: "cycles_start_matches_dispatch"

    # Contribution period ends the day before dispatch.
    add_check_constraint :cycles,
      "contribution_ends_on = dispatch_due_on - 1",
      name: "cycles_end_before_dispatch"

    add_index :cycles, :cycle_number, unique: true
    add_index :cycles, :dispatch_due_on, unique: true
  end
end
