# frozen_string_literal: true

module SampleApp1
  class TodosIndexController < MK::Controller
    route do |r|
      page = r.page
      Todo.order(:id).limit(page[:limit], page[:offset])
    end
  end
end
