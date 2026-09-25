# frozen_string_literal: true

module SampleApp27
  class SubmittedBallot < Sequel::Model(DB[:submitted_ballots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
  end
end
