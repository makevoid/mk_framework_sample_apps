# frozen_string_literal: true

module SampleApp19
  # Formats create responses for collections.
  class CollectionsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
