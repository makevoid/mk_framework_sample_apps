# frozen_string_literal: true

module SampleApp21
  class OperationsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Operation, :operations)
    end
  end
end
