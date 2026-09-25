# frozen_string_literal: true

module SampleApp5
  class DeliveriesCreateHandler < MK::Handler
    handler do |r|
      { card: model.slice(*Card.public_attributes_list) }
    end
  end
end
