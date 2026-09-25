# frozen_string_literal: true

module SampleApp19
  # Handles collections requests for the create action.
  class CollectionsCreateController < MK::Controller
    route do |r|
      Domain.collections_create(r)
    end
  end
end
