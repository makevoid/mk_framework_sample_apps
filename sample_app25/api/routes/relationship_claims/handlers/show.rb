# frozen_string_literal: true

module SampleApp25
  class RelationshipClaimsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
