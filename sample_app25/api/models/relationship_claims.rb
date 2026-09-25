# frozen_string_literal: true

module SampleApp25
  class RelationshipClaim < Sequel::Model(DB[:relationship_claims])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:kind, :argument, :status]
    end
  end
end
