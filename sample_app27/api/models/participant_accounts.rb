# frozen_string_literal: true

module SampleApp27
  class ParticipantAccount < Sequel::Model(DB[:participant_accounts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :email, :password_hash, :role]
    end
  end
end
