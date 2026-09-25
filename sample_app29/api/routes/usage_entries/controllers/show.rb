# frozen_string_literal: true

module SampleApp29
  class UsageEntriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :usage_entries)
    end
  end
end
