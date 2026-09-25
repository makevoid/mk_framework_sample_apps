# frozen_string_literal: true

module SampleApp30
  class SettlementsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :settlements)
    end
  end
end
