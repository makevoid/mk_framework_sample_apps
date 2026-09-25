# frozen_string_literal: true

module SampleApp21
  class MaterialsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
