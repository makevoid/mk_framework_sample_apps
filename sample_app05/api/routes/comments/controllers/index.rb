# frozen_string_literal: true

module SampleApp5
  class CommentsIndexController < MK::Controller
    route do |r|
      card = Card[r.path_params.fetch(:card_id)]
      raise MK::NotFound, 'Card not found' unless card

      page = r.page
      card.comments_dataset.order(:id).limit(page[:limit], page[:offset]).all
    end
  end
end
