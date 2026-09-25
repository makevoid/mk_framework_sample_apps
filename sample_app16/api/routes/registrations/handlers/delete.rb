# frozen_string_literal: true

module SampleApp16
  # Formats delete responses for registrations.
  class RegistrationsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
