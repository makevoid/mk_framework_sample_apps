# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindow < Sequel::Model(DB[:availability_windows])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      errors.add(:ends_at, 'must be later than start') unless starts_at && ends_at && ends_at > starts_at
    end
  end
end
