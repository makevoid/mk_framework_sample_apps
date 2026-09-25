# frozen_string_literal: true

module SampleApp23
  class MembershipsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :memberships)
    end
  end
end
