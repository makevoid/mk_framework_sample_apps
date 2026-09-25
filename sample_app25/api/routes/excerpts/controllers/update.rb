# frozen_string_literal: true

module SampleApp25
  class ExcerptsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :excerpts)
    end
  end
end
