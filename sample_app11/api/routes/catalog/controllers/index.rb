# frozen_string_literal: true

module SampleApp11
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      { roles: Job::ROLES, seniorities: Job::SENIORITIES, remote_policies: Job::REMOTE_POLICIES, employment_types: Job::EMPLOYMENT_TYPES,
        skills: DB[:skills].where(id: DB[:job_skills].where(job_id: Job.live.select(:id)).select(:skill_id)).order(:name).all, total_jobs: Job.live.count,
        total_companies: DB[:companies].count }
    end
  end
end
