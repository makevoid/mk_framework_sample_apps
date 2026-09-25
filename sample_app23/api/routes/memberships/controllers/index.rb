# frozen_string_literal: true

module SampleApp23
  class MembershipsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :memberships)
    end
  end
end
