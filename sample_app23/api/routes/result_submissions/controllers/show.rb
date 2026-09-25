# frozen_string_literal: true

module SampleApp23
  class ResultSubmissionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :result_submissions)
    end
  end
end
