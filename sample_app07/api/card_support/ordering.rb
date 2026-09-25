# frozen_string_literal: true

module SampleApp7
  # Updates contiguous lane positions within the controller's write transaction.
  module CardOrdering
    def lane(status)
      Card.where(status: status, archived: false)
    end

    def reposition?(record, previous, values, create)
      create || values.key?(:position) || previous[:status] != record.status || previous[:archived] != record.archived
    end

    def reposition_card(record, previous, values, create)
      assign_position(record, previous, values, create)
      compact_previous_lane(record, previous)
      expand_destination_lane(record, create) unless record.archived
    end

    def assign_position(record, previous, values, create)
      if record.archived
        raise MK::BadRequest, 'Archived cards cannot have a position' if values.key?(:position)

        record.position = nil
      else
        size = destination_lane(record, create).count
        position = values.fetch(:position) { same_lane?(record, previous) ? previous[:position] : size }
        raise MK::ValidationError.new(details: { position: ["must be between 0 and #{size}"] }) if position > size

        record.position = position
      end
    end

    def same_lane?(record, previous)
      previous && !previous[:archived] && previous[:status] == record.status
    end

    def destination_lane(record, create)
      destination = lane(record.status)
      create ? destination : destination.exclude(id: record.id)
    end

    def compact_previous_lane(record, previous)
      return unless previous && !previous[:archived]

      lane(previous[:status]).exclude(id: record.id)
                             .where(Sequel[:position] > previous[:position])
                             .update(position: Sequel[:position] - 1, updated_at: Time.now)
    end

    def expand_destination_lane(record, create)
      destination_lane(record, create).where(Sequel[:position] >= record.position)
                                      .update(position: Sequel[:position] + 1, updated_at: Time.now)
    end
  end
end
