# frozen_string_literal: true

module SampleApp26
  class TestQuestionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :test_questions)
    end
  end
end
