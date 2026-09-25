# frozen_string_literal: true

module SampleApp26
  class TestQuestionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :test_questions)
    end
  end
end
