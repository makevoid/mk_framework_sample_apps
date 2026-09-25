# frozen_string_literal: true

module SampleApp31
  class StorageStatesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :storage_states)
    end
  end
end
