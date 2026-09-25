# frozen_string_literal: true

module SampleApp30
  class SettlementsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :settlements)
    end
  end
end
