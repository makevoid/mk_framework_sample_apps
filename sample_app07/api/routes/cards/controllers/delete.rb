# frozen_string_literal: true

require_relative '../../../card_support/operations'

module SampleApp7
  # Handles cards requests for the delete action.
  class CardsDeleteController < MK::Controller
    include CardOperations

    route do |r|
      delete_card(r)
    end
  end
end
