# frozen_string_literal: true

module SampleApp32
  class VisitsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :visits)
    end
  end
end
