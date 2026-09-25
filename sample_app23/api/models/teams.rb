# frozen_string_literal: true

module SampleApp23
  class Team < Sequel::Model(DB[:teams])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:name, :code]
      errors.add(:code, 'use 2–4 uppercase letters') unless /\A[A-Z]{2,4}\z/.match?(code.to_s)
      errors.add(:color, 'use a hex color') unless /\A#[0-9a-fA-F]{6}\z/.match?(color.to_s)
    end
  end
end
