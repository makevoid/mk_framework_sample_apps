# frozen_string_literal: true

module SampleApp24
  class ReviewDecisionsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
