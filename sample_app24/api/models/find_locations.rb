# frozen_string_literal: true

module SampleApp24
  class FindLocation < Sequel::Model(DB[:find_locations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:reason]
    end
  end
end
