# frozen_string_literal: true

module SampleApp14
  # Formats show responses for resources.
  class ResourcesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
