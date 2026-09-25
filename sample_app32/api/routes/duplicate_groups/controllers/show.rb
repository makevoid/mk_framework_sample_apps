# frozen_string_literal: true

module SampleApp32
  class DuplicateGroupsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :duplicate_groups)
    end
  end
end
