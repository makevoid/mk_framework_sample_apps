# frozen_string_literal: true

module SampleApp25
  class PeopleShowController < MK::Controller
    route do |r|
      Catalog.show(r, :people)
    end
  end
end
