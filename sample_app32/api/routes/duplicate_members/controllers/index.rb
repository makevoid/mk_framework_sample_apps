# frozen_string_literal: true

module SampleApp32
  class DuplicateMembersIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :duplicate_members)
    end
  end
end
