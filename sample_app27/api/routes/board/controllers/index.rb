# frozen_string_literal: true

module SampleApp27
  class BoardIndexController < MK::Controller
    route do |r|
      Board.load(r)
    end
  end
end
