# frozen_string_literal: true

module SampleApp25
  class NamesIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
