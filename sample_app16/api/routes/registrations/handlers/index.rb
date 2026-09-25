# frozen_string_literal: true

module SampleApp16
  # Formats index responses for registrations.
  class RegistrationsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
