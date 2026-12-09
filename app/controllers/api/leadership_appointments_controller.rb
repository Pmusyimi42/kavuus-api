class Api::LeadershipAppointmentsController < Api::BaseController
  def create
    actor = Current.user.member

    unless actor
      return render json: {
        error: "An active membership is required"
      }, status: :forbidden
    end

    member = Member.find(params[:member_id])

    appointment = LeadershipAppointmentService.new(
      actor: actor,
      member: member,
      position: params[:position]
    ).call

    render json: {
      message: "Leadership appointment created successfully",
      appointment: {
        id: appointment.id,
        position: appointment.position,
        start_date: appointment.start_date,
        member: {
          full_name: appointment.member.full_name,
          membership_number: appointment.member.membership_number
        }
      }
    }, status: :created

  rescue ActiveRecord::RecordNotFound
    render json: {
      error: "Member not found"
    }, status: :not_found

  rescue ArgumentError => error
    status = if error.message == "Only the active Chairperson can appoint leaders"
      :forbidden
    else
      :unprocessable_entity
    end

    render json: {
      error: error.message
    }, status: status

  rescue ActiveRecord::RecordInvalid => error
    render json: {
      error: error.record.errors.full_messages
    }, status: :unprocessable_entity
  end

  def history
    appointments = LeadershipAppointment
                    .includes(:member)
                    .order(start_date: :desc, id: :desc)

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
