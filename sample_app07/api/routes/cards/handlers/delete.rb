# frozen_string_literal: true

module SampleApp7
  # Formats delete responses for cards.
  class CardsDeleteHandler < MK::Handler
    handler do |r|
      { message: 'Card deleted successfully', card: model.slice(*Card.public_attributes_list) }
    end
  end
end
