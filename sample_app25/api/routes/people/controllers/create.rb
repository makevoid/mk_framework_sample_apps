# frozen_string_literal: true

module SampleApp25
  class PeopleCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :people)
    end
  end
end
