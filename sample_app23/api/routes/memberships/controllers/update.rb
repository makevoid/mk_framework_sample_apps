# frozen_string_literal: true

module SampleApp23
  class MembershipsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :memberships)
    end
  end
end
