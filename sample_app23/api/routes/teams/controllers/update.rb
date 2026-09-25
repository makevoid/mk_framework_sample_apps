# frozen_string_literal: true

module SampleApp23
  class TeamsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :teams)
    end
  end
end
