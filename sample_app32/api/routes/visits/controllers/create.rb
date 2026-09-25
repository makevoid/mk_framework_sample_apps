# frozen_string_literal: true

module SampleApp32
  class VisitsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :visits)
    end
  end
end
