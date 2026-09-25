# frozen_string_literal: true

module SampleApp32
  class DuplicateGroupsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :duplicate_groups)
    end
  end
end
