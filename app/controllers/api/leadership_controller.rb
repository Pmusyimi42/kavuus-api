class Api::LeadershipController < Api::BaseController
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
end
