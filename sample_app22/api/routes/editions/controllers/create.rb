# frozen_string_literal: true

module SampleApp22
  class EditionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :editions)
    end
  end
end
