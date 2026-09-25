# frozen_string_literal: true

module SampleApp2
  class CheckinsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      { checkin: model.slice(*Checkin.public_attributes_list) }
    end
  end
end
