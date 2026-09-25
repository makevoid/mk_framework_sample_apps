# frozen_string_literal: true

module SampleApp32
  class VisitsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :visits)
    end
  end
end
