# frozen_string_literal: true

module SampleApp25
  class NamesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :names)
    end
  end
end
