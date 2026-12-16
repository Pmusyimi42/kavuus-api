
class LeadershipAppointmentService
  def initialize(actor:, member:, position:)
    @actor = actor
    @member = member
    @position = position
  end

  def call
    unless LeadershipAppointment::POSITIONS.include?(@position)
      raise ArgumentError, "Invalid leadership position"
    end
    LeadershipAppointment.transaction do
      locked_members = Member.where(
        id: [ @actor.id, @member.id ].uniq
      ).order(:id).lock.to_a

      actor = locked_members.find { |member| member.id == @actor.id }
      member = locked_members.find { |record| record.id == @member.id }

      unless actor.status == "active" &&
             actor.leadership_appointments.exists?(
               position: "chairperson",
               end_date: nil
             )
        raise ArgumentError, "Only the active Chairperson can appoint leaders"
      end

      unless member.status == "active"
        raise ArgumentError, "The proposed appointee must be an active member"
      end

      if member.leadership_appointments.where(end_date: nil).exists?
        raise ArgumentError, "The proposed appointee already holds an active leadership position"
      end

      current_appointment = LeadershipAppointment
        .lock
        .find_by(position: @position, end_date: nil)

      current_appointment&.update!(end_date: Date.current)

      LeadershipAppointment.create!(
        member: member,
        position: @position,
        start_date: Date.current
      )
    end
  end
end
