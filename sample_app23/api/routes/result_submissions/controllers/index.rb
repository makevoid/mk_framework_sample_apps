# frozen_string_literal: true

module SampleApp23
  class ResultSubmissionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :result_submissions)
    end
  end
end
