# frozen_string_literal: true

module SampleApp31
  class StorageStatesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :storage_states)
    end
  end
end
