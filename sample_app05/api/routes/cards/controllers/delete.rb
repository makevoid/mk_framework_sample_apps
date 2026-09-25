# frozen_string_literal: true

module SampleApp5
  class CardsDeleteController < MK::Controller
    route do |r|
      Card[r.path_params.fetch(:id)] or raise MK::NotFound, 'Card not found'
    end
  end
end
