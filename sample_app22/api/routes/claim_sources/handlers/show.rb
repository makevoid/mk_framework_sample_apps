# frozen_string_literal: true

module SampleApp22
  class ClaimSourcesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
