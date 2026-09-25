# frozen_string_literal: true

module SampleApp21
  class OperationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Operation, :operations)
    end
  end
end
