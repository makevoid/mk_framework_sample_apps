# frozen_string_literal: true

module SampleApp29
  class PlotAssignment < Sequel::Model(DB[:plot_assignments])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :cells]
    end
  end
end
