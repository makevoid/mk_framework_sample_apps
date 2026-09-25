# frozen_string_literal: true

module SampleApp25
  class TreeSnapshot < Sequel::Model(DB[:tree_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:title, :notes, :manifest]
    end
  end
end
