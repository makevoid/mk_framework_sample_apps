# frozen_string_literal: true

module SampleApp23
  class Membership < Sequel::Model(DB[:memberships])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_integer [:shirt_number]
      errors.add(:shirt_number, 'must be 1–99') unless (1..99).cover?(shirt_number.to_i)
    end
  end
end
