# frozen_string_literal: true

module SampleApp23
  class MembershipsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :memberships)
    end
  end
end
