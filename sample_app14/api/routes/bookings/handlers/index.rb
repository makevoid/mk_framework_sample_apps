# frozen_string_literal: true

module SampleApp14
  # Formats index responses for bookings.
  class BookingsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
