# frozen_string_literal: true

module SampleApp32
  class EncountersUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :encounters)
    end
  end
end
