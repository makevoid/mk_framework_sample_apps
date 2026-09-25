# frozen_string_literal: true

module SampleApp29
  class UsageEntriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :usage_entries)
    end
  end
end
