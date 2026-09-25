# frozen_string_literal: true

module SampleApp24
  class FindLocationsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
