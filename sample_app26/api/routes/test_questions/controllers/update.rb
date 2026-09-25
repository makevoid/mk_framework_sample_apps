# frozen_string_literal: true

module SampleApp26
  class TestQuestionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :test_questions)
    end
  end
end
