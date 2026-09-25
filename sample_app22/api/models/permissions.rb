# frozen_string_literal: true

module SampleApp22
  class Permission < Sequel::Model(DB[:permissions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:reviewer, :notes]
      validates_includes ['cleared', 'denied'], :decision
    end
  end
end
