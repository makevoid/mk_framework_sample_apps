# frozen_string_literal: true

module SampleApp11
  # Handles jobs requests for the index action.
  class JobsIndexController < MK::Controller
    route do |r|
      Board.list(r)
    end
  end
end
