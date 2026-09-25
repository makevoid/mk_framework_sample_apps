# frozen_string_literal: true

module SampleApp25
  class ParticipationsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
