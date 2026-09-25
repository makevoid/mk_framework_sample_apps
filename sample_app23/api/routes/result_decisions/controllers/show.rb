# frozen_string_literal: true

module SampleApp23
  class ResultDecisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :result_decisions)
    end
  end
end
