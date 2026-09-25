# frozen_string_literal: true

module SampleApp21
  class OperationsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Operation, :operations)
    end
  end
end
