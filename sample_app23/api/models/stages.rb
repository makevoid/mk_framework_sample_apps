# frozen_string_literal: true

module SampleApp23
  class Stage < Sequel::Model(DB[:stages])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:name]
      validates_includes ['league', 'knockout'], :kind
    end
  end
end
