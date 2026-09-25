# frozen_string_literal: true

module SampleApp23
  class ResultDecisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :result_decisions)
    end
  end
end
