# frozen_string_literal: true

module SampleApp19
  # Formats update responses for collections.
  class CollectionsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
