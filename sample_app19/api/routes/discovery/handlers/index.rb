# frozen_string_literal: true

module SampleApp19
  # Formats index responses for discovery.
  class DiscoveryIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
