# frozen_string_literal: true

module SampleApp2
  class CheckinsDeleteHandler < MK::Handler
    handler do |r|
      { checkin: model.slice(*Checkin.public_attributes_list) }
    end
  end
end
