# frozen_string_literal: true

require_relative '../../../card_support/operations'

module SampleApp7
  # Handles cards requests for the update action.
  class CardsUpdateController < MK::Controller
    include CardOperations

    route do |r|
      write_card(r)
    end
  end
end
