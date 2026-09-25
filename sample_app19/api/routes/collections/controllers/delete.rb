# frozen_string_literal: true

module SampleApp19
  # Handles collections requests for the delete action.
  class CollectionsDeleteController < MK::Controller
    route do |r|
      Domain.collections_delete(r)
    end
  end
end
