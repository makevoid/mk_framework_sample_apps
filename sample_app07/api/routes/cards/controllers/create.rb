# frozen_string_literal: true

require_relative '../../../card_support/operations'

module SampleApp7
  # Handles cards requests for the create action.
  class CardsCreateController < MK::Controller
    include CardOperations

    route do |r|
      write_card(r, create: true)
    end
  end
end
