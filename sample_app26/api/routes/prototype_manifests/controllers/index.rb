# frozen_string_literal: true

module SampleApp26
  class PrototypeManifestsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :prototype_manifests)
    end
  end
end
