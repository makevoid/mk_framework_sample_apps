# frozen_string_literal: true

module SampleApp27
  class BallotChoice < Sequel::Model(DB[:ballot_choices])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
  end
end
