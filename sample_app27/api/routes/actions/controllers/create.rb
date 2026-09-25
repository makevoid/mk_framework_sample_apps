# frozen_string_literal: true

module SampleApp27
  class ActionsCreateController < MK::Controller
    route do |r|
      Voting.perform(r)
    end
  end
end
