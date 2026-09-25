# frozen_string_literal: true

module SampleApp23
  class TeamsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
