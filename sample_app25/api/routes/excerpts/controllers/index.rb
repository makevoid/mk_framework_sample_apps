# frozen_string_literal: true

module SampleApp25
  class ExcerptsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :excerpts)
    end
  end
end
