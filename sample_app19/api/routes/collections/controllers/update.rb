# frozen_string_literal: true

module SampleApp19
  # Handles collections requests for the update action.
  class CollectionsUpdateController < MK::Controller
    route do |r|
      Domain.collections_update(r)
    end
  end
end
