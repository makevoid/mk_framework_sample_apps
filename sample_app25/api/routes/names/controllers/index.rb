# frozen_string_literal: true

module SampleApp25
  class NamesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :names)
    end
  end
end
