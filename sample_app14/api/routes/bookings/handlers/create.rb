# frozen_string_literal: true

module SampleApp14
  # Formats create responses for bookings.
  class BookingsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
