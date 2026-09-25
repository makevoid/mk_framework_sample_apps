# frozen_string_literal: true

module SampleApp19
  # Formats show responses for collections.
  class CollectionsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
