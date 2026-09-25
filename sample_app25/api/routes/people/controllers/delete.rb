# frozen_string_literal: true

module SampleApp25
  class PeopleDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :people)
    end
  end
end
