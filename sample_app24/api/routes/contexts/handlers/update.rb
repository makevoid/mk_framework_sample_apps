# frozen_string_literal: true

module SampleApp24
  class ContextsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
