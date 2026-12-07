class CreateLeadershipAppointments < ActiveRecord::Migration[8.1]
  def change
    create_table :leadership_appointments do |t|
      t.references :member, null: false, foreign_key: true
      t.string :position, null: false
      t.date :start_date, null: false
      t.date :end_date

      t.timestamps
    end

    add_check_constraint :leadership_appointments,
      "position IN ('chairperson', 'vice_chairperson', 'treasurer', 'secretary')",
      name: "valid_leadership_position"

    add_check_constraint :leadership_appointments,
      "end_date IS NULL OR end_date >= start_date",
      name: "valid_leadership_appointment_dates"

    add_index :leadership_appointments,
      :position,
      unique: true,
      where: "end_date IS NULL",
      name: "index_active_appointment_per_position"

    add_index :leadership_appointments,
      :member_id,
      unique: true,
      where: "end_date IS NULL",
      name: "index_active_appointment_per_member"
  end
end
