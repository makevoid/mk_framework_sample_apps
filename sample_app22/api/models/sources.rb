# frozen_string_literal: true

module SampleApp22
  class Source < Sequel::Model(DB[:sources])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:name, :excerpt]
      validates_includes ['document', 'interview', 'observation'], :kind
    end
  end
end
