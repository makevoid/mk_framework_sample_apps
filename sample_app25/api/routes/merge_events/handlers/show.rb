# frozen_string_literal: true

module SampleApp25
  class MergeEventsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
