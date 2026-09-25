# frozen_string_literal: true

module SampleApp14
  # Formats delete responses for blocks.
  class BlocksDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
