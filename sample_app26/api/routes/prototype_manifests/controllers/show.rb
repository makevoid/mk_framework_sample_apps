# frozen_string_literal: true

module SampleApp26
  class PrototypeManifestsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :prototype_manifests)
    end
  end
end
