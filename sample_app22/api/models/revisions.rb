# frozen_string_literal: true

module SampleApp22
  class Revision < Sequel::Model(DB[:revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:title, :body]
    end
  end
end
