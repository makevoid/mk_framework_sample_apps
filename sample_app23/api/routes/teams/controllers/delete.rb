# frozen_string_literal: true

module SampleApp23
  class TeamsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :teams)
    end
  end
end
