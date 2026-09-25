# frozen_string_literal: true

module SampleApp32
  class VisitsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :visits)
    end
  end
end
