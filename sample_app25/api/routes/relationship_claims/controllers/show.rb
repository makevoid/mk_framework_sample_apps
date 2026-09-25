# frozen_string_literal: true

module SampleApp25
  class RelationshipClaimsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :relationship_claims)
    end
  end
end
