# frozen_string_literal: true

module SampleApp25
  class PeopleIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :people)
    end
  end
end
