# frozen_string_literal: true

require 'uri'
require 'date'
module SampleApp11
  # Queries and manages the job board and its related records.
  module Board
    LIST_FIELDS = { q: String, role: String, seniority: String, remote_policy: String, employment_type: String, location: String, currency: String,
                    min_salary: [String, Integer], skills: String, company_id: [String, Integer], status: String }.freeze
    JOB_FIELDS = { title: String, description: String, role: String, seniority: String, location: String, remote_policy: String, employment_type: String,
                   salary_min: Integer, salary_max: Integer, currency: String, status: String, company_id: Integer, expires_at: String,
                   review_note: String, required_skills: Array, preferred_skills: Array }.freeze
    def self.company_scope(user)
      user[:role] == 'admin' ? DB[:companies] : DB[:companies].where(owner_id: user[:id])
    end

    def self.managed_jobs(user)
      user[:role] == 'admin' ? Job.dataset : Job.where(company_id: company_scope(user).select(:id))
    end
  end
end

require_relative 'board/queries'
require_relative 'board/filters'
require_relative 'board/job_writes'
require_relative 'board/companies'
require_relative 'board/applications'
