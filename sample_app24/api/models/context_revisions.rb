# frozen_string_literal: true

module SampleApp24
  class ContextRevision < Sequel::Model(DB[:context_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :kind, :description, :dating, :reason]
    end
  end
end
