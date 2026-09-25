# frozen_string_literal: true

module SampleApp26
  class TestQuestionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :test_questions)
    end
  end
end
