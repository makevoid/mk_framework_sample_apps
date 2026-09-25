# frozen_string_literal: true

module SampleApp14
  # Formats delete responses for bookings.
  class BookingsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
