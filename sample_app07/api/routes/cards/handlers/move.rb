# frozen_string_literal: true

module SampleApp7
  # Formats move responses for cards.
  class CardsMoveHandler < MK::Handler
    handler do |r|
      { message: 'Card moved', card: model.slice(*Card.public_attributes_list) }
    end
  end
end
