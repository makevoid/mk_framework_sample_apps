# frozen_string_literal: true

module SampleApp14
  # Formats index responses for resources.
  class ResourcesIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
