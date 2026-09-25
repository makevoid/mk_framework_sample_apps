# frozen_string_literal: true

module SampleApp25
  class ExcerptsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :excerpts)
    end
  end
end
