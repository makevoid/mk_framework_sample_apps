# frozen_string_literal: true

module SampleApp22
  class FindingsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :findings)
    end
  end
end
