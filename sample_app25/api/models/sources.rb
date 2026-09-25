# frozen_string_literal: true

module SampleApp25
  class Source < Sequel::Model(DB[:sources])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:title, :reference, :kind, :notes, :asset_key]
    end
  end
end
