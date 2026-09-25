# frozen_string_literal: true

require 'date'
require_relative '../../../card_support/filters'

module SampleApp7
  # Handles board requests for the index action.
  class BoardIndexController < MK::Controller
    include CardFilters

    route do |r|
      page = r.page
      scope = filtered_dataset(r)
      raise MK::BadRequest, 'Use /cards?archived=true to browse the archive' if MK::Input.new(r.GET).permit(archived: :boolean)[:archived]

      DB.transaction do
        columns = Card::STATUSES.map do |status|
          cards = scope.where(status: status)
          { status: status, total: cards.count, cards: cards.limit(page[:limit], page[:offset]).all }
        end
        { columns: columns, total: columns.sum { |column| column[:total] }, **page }
      end
    end
  end
end
