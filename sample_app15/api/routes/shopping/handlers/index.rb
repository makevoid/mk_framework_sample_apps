# frozen_string_literal: true

module SampleApp15
  # Formats index responses for shopping.
  class ShoppingIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
