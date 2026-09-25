# frozen_string_literal: true

module SampleApp2
  class CheckinsIndexController < MK::Controller
    route do |r|
      page = r.page
      values = r.input.permit(from: String, to: String)
      dataset = Checkin.order(:day, :id)
      dataset = dataset.where { day >= values[:from] } if values[:from]
      dataset = dataset.where { day <= values[:to] } if values[:to]
      dataset.limit(page[:limit], page[:offset])
    end
  end
end
