# frozen_string_literal: true

module SampleApp21
  class OperationsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Operation, :operations)
    end
  end
end
