# frozen_string_literal: true

module SampleApp32
  class SurveyProtocolsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :survey_protocols)
    end
  end
end
