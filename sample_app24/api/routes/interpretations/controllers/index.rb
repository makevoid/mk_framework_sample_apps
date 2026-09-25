# frozen_string_literal: true

module SampleApp24
  class InterpretationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :interpretations)
    end
  end
end
