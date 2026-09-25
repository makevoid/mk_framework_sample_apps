# frozen_string_literal: true

module SampleApp24
  class Site < Sequel::Model(DB[:sites])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :description]
    end
  end
end
