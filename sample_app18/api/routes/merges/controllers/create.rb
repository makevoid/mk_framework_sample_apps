# frozen_string_literal: true

module SampleApp18
  # Handles merges requests for the create action.
  class MergesCreateController < MK::Controller
    route do |r|
      Domain.merges_create(r)
    end
  end
end
