# frozen_string_literal: true

module SampleApp23
  class Competition < Sequel::Model(DB[:competitions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:name, :season]
      validates_integer [:win_points, :draw_points]
      errors.add(:win_points, 'must be 1–10') unless (1..10).cover?(win_points.to_i)
      errors.add(:draw_points, 'must be between zero and win points') unless (0..win_points.to_i).cover?(draw_points.to_i)
    end
  end
end
