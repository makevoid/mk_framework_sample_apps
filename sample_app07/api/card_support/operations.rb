# frozen_string_literal: true

require 'date'
require_relative 'attributes'
require_relative 'ordering'

module SampleApp7
  # Handles card persistence and keeps lane changes inside immediate transactions.
  module CardOperations
    include MK::Persistence
    include CardAttributes
    include CardOrdering

    def find(request)
      Card[request.path_params.fetch(:id)] or raise MK::NotFound, 'Card not found'
    end

    # Return raw values after explicit persistence so dispatch never saves twice.
    def write_card(request, create: false, move: false)
      values = attributes(request, move: move)
      DB.transaction(mode: :immediate) do
        record = create ? Card.new : find(request)
        raise MK::Conflict, 'Restore an archived card before moving it' if move && record.archived

        previous = record.values.dup unless create
        record.set(values.reject { |key, _| key == :position })
        reposition_card(record, previous, values, create) if reposition?(record, previous, values, create)
        persist(record).values
      end
    end

    def delete_card(request)
      DB.transaction(mode: :immediate) do
        record = find(request)
        destroy(record)
        unless record.archived
          lane(record.status).where(Sequel[:position] > record.position)
                             .update(position: Sequel[:position] - 1, updated_at: Time.now)
        end
        record.values
      end
    end
  end
end
