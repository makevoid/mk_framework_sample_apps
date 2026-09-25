# frozen_string_literal: true

module SampleApp22
  class PermissionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :permissions)
    end
  end
end
