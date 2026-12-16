class Api::LeadershipController < Api::BaseController
  before_action :require_active_member, only: %i[index history]

  def index
    appointments = LeadershipAppointment
                    .includes(:member)
                    .where(end_date: nil)
                    .index_by(&:position)

    leadership = LeadershipAppointment::POSITIONS.index_with do |position|
      appointment = appointments[position]

      {
        member: if appointment
          {
            full_name: appointment.member.full_name,
            membership_number: appointment.member.membership_number
          }
                else
          nil
                end
      }
    end

    render json: {
      leadership: leadership
    }
  end

  def history
    appointments = LeadershipAppointment
                    .includes(:member)
                    .order(start_date: :desc)

    render json: {
      appointments: appointments.map do |appointment|
        {
          id: appointment.id,
          position: appointment.position,
          start_date: appointment.start_date,
          end_date: appointment.end_date,
          member: {
            full_name: appointment.member.full_name,
            membership_number: appointment.member.membership_number
          }
        }
      end
    }
  end
end
