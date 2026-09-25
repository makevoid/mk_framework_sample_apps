# frozen_string_literal: true

module SampleApp32
  class SurveyProtocolsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :survey_protocols)
    end
  end
end
