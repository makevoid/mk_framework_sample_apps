# frozen_string_literal: true

module SampleApp25
  class RelationshipClaimsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :relationship_claims)
    end
  end
end
