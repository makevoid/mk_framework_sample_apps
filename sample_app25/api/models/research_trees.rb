# frozen_string_literal: true

module SampleApp25
  class ResearchTree < Sequel::Model(DB[:research_trees])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :description]
    end
  end
end
