# frozen_string_literal: true

module SampleApp32
  class DuplicateMembersShowController < MK::Controller
    route do |r|
      Catalog.show(r, :duplicate_members)
    end
  end
end
