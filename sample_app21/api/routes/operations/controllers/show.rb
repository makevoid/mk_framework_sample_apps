# frozen_string_literal: true

module SampleApp21
  class OperationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Operation, :operations)
    end
  end
end
