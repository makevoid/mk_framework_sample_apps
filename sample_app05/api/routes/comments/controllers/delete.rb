# frozen_string_literal: true

module SampleApp5
  class CommentsDeleteController < MK::Controller
    route do |r|
      comments = Comment.where(id: r.path_params.fetch(:id))
      if (card_id = r.path_params[:card_id])
        card = Card[card_id]
        raise MK::NotFound, 'Card not found' unless card

        comments = card.comments_dataset.where(id: r.path_params.fetch(:id))
      end
      comment = comments.first
      raise MK::NotFound, 'Comment not found' unless comment

      comment
    end
  end
end
