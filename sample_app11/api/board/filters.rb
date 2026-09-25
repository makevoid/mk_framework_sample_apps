# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp11
  # Filters operations for board.
  module Board
    def self.filter_jobs(scope, input, manage)
      fields = [:role, :seniority, :remote_policy, :employment_type, :currency, :company_id]
      fields << :status if manage
      fields.each { |key| scope = scope.where(key => input[key]) if input[key] && input[key] != '' }
      scope = search_jobs(scope, input)
      scope = salary_filter(scope, input)
      skills_filter(scope, input[:skills])
    end

    def self.search_jobs(scope, input)
      [:q, :location].each do |key|
        next if input.fetch(key, '').empty?
        raise MK::BadRequest, 'Search is too long' if input[key].length > 120

        pattern = "%#{scope.escape_like(input[key])}%"
        scope = scope.where(key == :q ? job_search_condition(pattern) : Sequel.ilike(:location, pattern))
      end
      scope
    end

    def self.job_search_condition(pattern)
      companies = DB[:companies].where(Sequel.ilike(:name, pattern)).select(:id)
      Sequel.ilike(:title, pattern) | Sequel.ilike(:description, pattern) | Sequel.expr(company_id: companies)
    end

    def self.salary_filter(scope, input)
      return scope unless input[:min_salary]
      raise MK::BadRequest, 'Select a currency when filtering salary' unless %w[CHF EUR USD GBP].include?(input[:currency])
      raise MK::BadRequest, 'Salary must be nonnegative' if input[:min_salary].negative?

      scope.where { salary_min >= input[:min_salary] }
    end

    def self.skills_filter(scope, skills)
      return scope if skills.to_s.empty?

      names = skills.downcase.split(',').map(&:strip).reject(&:empty?)
      raise MK::BadRequest, 'Use up to 12 skills' if names.length > 12 || skills.length > 400

      skill_ids = DB[:skills].where(name: names).select(:id)
      scope.where(id: DB[:job_skills].where(skill_id: skill_ids).select(:job_id))
    end
  end
end
