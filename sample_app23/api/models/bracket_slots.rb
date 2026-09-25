# frozen_string_literal: true

module SampleApp23
  class BracketSlot < Sequel::Model(DB[:bracket_slots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
    end
  end
end
