# frozen_string_literal: true

module SampleApp17
  # Formats show responses for groups.
  class GroupsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
