# frozen_string_literal: true

module SampleApp24
  class InterpretationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :interpretations)
    end
  end
end
