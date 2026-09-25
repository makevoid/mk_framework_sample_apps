# frozen_string_literal: true

module SampleApp25
  class ExcerptsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :excerpts)
    end
  end
end
