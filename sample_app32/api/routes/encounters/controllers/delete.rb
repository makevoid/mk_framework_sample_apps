# frozen_string_literal: true

module SampleApp32
  class EncountersDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :encounters)
    end
  end
end
