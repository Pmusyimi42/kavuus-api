class RotationActivationService
  def initialize(actor:, rotation_schedule:)
    @actor = actor
    @rotation_schedule = rotation_schedule
  end

  def call
    RotationSchedule.transaction do
      actor = Member.lock.find(@actor.id)
      rotation_schedule = RotationSchedule.lock.find(@rotation_schedule.id)

      unless actor.can_review_membership_applications?
        raise ArgumentError, "You are not authorized to activate rotations"
      end

      unless rotation_schedule.status == "preparing"
        raise ArgumentError, "Only preparing rotations can be activated"
      end

      rotation_schedule.update!(
        status: "active",
        started_at: Time.current,
        started_by: actor
      )

      rotation_schedule
    end
  end
end
