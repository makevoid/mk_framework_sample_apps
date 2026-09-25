# frozen_string_literal: true

module SampleApp32
  class ActionsCreateController < MK::Controller
    route do |r|
      Actions.perform(r)
    end
  end
end
