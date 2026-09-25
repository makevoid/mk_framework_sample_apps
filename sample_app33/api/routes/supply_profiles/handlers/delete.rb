# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesDeleteHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
