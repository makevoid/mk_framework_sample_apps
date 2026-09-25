# frozen_string_literal: true

module SampleApp27
  class ProjectProposal < Sequel::Model(DB[:project_proposals])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :description, :category, :asset_key]
    end
  end
end
