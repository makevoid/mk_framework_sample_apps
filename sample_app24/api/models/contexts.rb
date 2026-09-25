# frozen_string_literal: true

module SampleApp24
  class Context < Sequel::Model(DB[:contexts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :kind, :description, :dating]
    end
  end
end
