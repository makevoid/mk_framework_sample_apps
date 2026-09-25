# frozen_string_literal: true

module SampleApp23
  class StagesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
