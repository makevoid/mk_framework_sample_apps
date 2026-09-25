# frozen_string_literal: true

module SampleApp22
  class PermissionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :permissions)
    end
  end
end
