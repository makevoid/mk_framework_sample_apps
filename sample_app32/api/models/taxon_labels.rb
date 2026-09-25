# frozen_string_literal: true

module SampleApp32
  class TaxonLabel < Sequel::Model(DB[:taxon_labels])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :common_name, :group, :asset_key]
    end
  end
end
