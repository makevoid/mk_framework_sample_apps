# frozen_string_literal: true

module SampleApp30
  class ActionsCreateController < MK::Controller
    route do |r|
      Eras.perform(r)
    end
  end
end
