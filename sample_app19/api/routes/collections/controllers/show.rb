# frozen_string_literal: true

module SampleApp19
  # Handles collections requests for the show action.
  class CollectionsShowController < MK::Controller
    route do |r|
      Domain.collections_show(r)
    end
  end
end
