# frozen_string_literal: true

module SampleApp25
  class SourcesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
