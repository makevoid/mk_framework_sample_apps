# frozen_string_literal: true

module SampleApp25
  class NamesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
