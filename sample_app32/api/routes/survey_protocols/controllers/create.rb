# frozen_string_literal: true

module SampleApp32
  class SurveyProtocolsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :survey_protocols)
    end
  end
end
