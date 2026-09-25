# frozen_string_literal: true

module SampleApp19
  # Handles collections requests for the index action.
  class CollectionsIndexController < MK::Controller
    route do |r|
      Domain.collections_index(r)
    end
  end
end
