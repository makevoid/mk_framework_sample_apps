# frozen_string_literal: true

module SampleApp7
  class CommentsCreateController < MK::Controller
    route do |r|
      card = Card[r.path_params.fetch(:card_id)]
      raise MK::NotFound, 'Card not found' unless card

      attributes = r.input.permit(
        content: [String, NilClass],
        author: [String, NilClass]
      )
      Comment.new(attributes.merge(card_id: card.id))
    end
  end
end
