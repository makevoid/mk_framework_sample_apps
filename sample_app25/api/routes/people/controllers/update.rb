# frozen_string_literal: true

module SampleApp25
  class PeopleUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :people)
    end
  end
end
