# frozen_string_literal: true

module SampleApp11
  # Sequel model and validation rules for job records.
  class Job < Sequel::Model(DB[:jobs])
    ROLES = %w[design frontend backend fullstack devops qa product].freeze
    SENIORITIES = %w[intern junior mid senior lead].freeze
    REMOTE_POLICIES = %w[remote hybrid onsite].freeze
    EMPLOYMENT_TYPES = %w[full-time part-time contract internship].freeze
    STATUSES = %w[draft pending published rejected closed expired].freeze
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :description, :location, :company_id, :expires_at]
      validates_max_length 140, :title
      validates_max_length 30_000, :description
      validates_max_length 120, :location
      validates_includes ROLES, :role
      validates_includes SENIORITIES, :seniority
      validates_includes REMOTE_POLICIES, :remote_policy
      validates_includes EMPLOYMENT_TYPES, :employment_type
      validates_includes STATUSES, :status
      validates_includes %w[CHF EUR USD GBP], :currency
      validates_max_length 1000, :review_note
      return if salary_min.is_a?(Integer) && salary_max.is_a?(Integer) && (0..1_000_000).cover?(salary_min) && (salary_min..1_000_000).cover?(salary_max)

      errors.add(:salary, 'must be an annual range between 0 and 1,000,000')
    end

    def self.live = where(status: 'published').where { expires_at >= Date.today }
  end
end
