# frozen_string_literal: true

module SampleApp7
  class CardsShowController < MK::Controller
    route do |r|
      record = Card[r.path_params.fetch(:id)] or raise MK::NotFound, 'Card not found'
      page = r.page
      { card: record, comments: record.comments_dataset.order(:id).limit(page[:limit], page[:offset]).all }
    end
  end
end
