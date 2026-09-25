# frozen_string_literal: true

module SampleApp23
  class MembershipsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :memberships)
    end
  end
end
