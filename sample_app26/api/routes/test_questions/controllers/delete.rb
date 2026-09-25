# frozen_string_literal: true

module SampleApp26
  class TestQuestionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :test_questions)
    end
  end
end
