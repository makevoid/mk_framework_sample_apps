# frozen_string_literal: true

module SampleApp10
  # Formats delete responses for admin entries.
  class AdminEntriesDeleteHandler < MK::Handler
    handler do |r|
      { deleted: true }
    end
  end
end
