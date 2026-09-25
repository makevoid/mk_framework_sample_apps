# frozen_string_literal: true

module SampleApp14
  # Formats update responses for manage resources.
  class ManageResourcesUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
