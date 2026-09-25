# frozen_string_literal: true

module SampleApp22
  class Edition < Sequel::Model(DB[:editions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:name]
      validates_integer [:issue_number, :page_count]
      errors.add(:page_count, 'must be between 1 and 24') unless (1..24).cover?(page_count.to_i)
      errors.add(:issue_number, 'must be positive') unless issue_number.to_i.positive?
    end
  end
end
