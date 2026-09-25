# frozen_string_literal: true

module SampleApp23
  class Fixture < Sequel::Model(DB[:fixtures])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      errors.add(:away_team_id, 'must differ from home team') if home_team_id == away_team_id
      errors.add(:ends_at, 'must be later than kickoff') unless starts_at && ends_at && ends_at > starts_at
    end
  end
end
