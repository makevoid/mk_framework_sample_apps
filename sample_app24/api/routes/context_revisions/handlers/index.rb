# frozen_string_literal: true

module SampleApp24
  class ContextRevisionsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
