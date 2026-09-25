# frozen_string_literal: true

module SampleApp32
  class VisitsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :visits)
    end
  end
end
