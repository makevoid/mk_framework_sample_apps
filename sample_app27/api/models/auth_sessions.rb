# frozen_string_literal: true

module SampleApp27
  class AuthSession < Sequel::Model(DB[:auth_sessions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:token_digest]
    end
  end
end
