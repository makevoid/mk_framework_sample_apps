# frozen_string_literal: true

module SampleApp10
  # Formats create responses for admin entries.
  class AdminEntriesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
