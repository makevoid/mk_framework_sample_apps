# frozen_string_literal: true

require_relative '../../../card_support/operations'

module SampleApp7
  # Handles cards requests for the move action.
  class CardsMoveController < MK::Controller
    include CardOperations

    route do |r|
      write_card(r, move: true)
    end
  end
end
