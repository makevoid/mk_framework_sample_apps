# frozen_string_literal: true

module SampleApp23
  class ActionsCreateController < MK::Controller
    route do |r|
      Operations.run(r)
    end
  end
end
