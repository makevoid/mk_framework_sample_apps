# frozen_string_literal: true

module SampleApp23
  class Player < Sequel::Model(DB[:players])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:name, :position]
    end
  end
end
