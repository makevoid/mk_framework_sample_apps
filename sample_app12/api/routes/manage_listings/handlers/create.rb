# frozen_string_literal: true

module SampleApp12
  # Formats create responses for manage listings.
  class ManageListingsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
