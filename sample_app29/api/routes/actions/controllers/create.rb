# frozen_string_literal: true

module SampleApp29
  class ActionsCreateController < MK::Controller
    route do |r|
      Publication.perform(r)
    end
  end
end
