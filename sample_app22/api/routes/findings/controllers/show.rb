# frozen_string_literal: true

module SampleApp22
  class FindingsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :findings)
    end
  end
end
