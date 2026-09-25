# frozen_string_literal: true

module SampleApp19
  # Formats delete responses for collections.
  class CollectionsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
