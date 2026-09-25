# frozen_string_literal: true

module SampleApp2
  class CheckinsIndexHandler < MK::Handler
    handler do |r|
      { checkins: model.map { |record| record.slice(*Checkin.public_attributes_list) } }
    end
  end
end
