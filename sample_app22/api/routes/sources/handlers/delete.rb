# frozen_string_literal: true

module SampleApp22
  class SourcesDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
