# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp11
  # Queries operations for board.
  module Board
    def self.job_hash(job, user: nil, private: false)
      value = job.values.dup
      value.delete(:review_note) unless private
      value[:effective_status] = job.status == 'published' && job.expires_at < Date.today ? 'expired' : job.status
      company = DB[:companies][id: job.company_id]
      value[:company] = company.slice(:id, :name, :description, :location, :website, :logo, :size)
      value.merge(job_skill_sets(job)).merge(job_flags(job, user))
    end

    def self.job_skill_sets(job)
      skills = DB[:job_skills].join(:skills, id: :skill_id).where(job_id: job.id).select(:name, :importance).order(:name).all
      { required_skills: skills.select { |skill| skill[:importance] == 'required' }.map { |skill| skill[:name] },
        preferred_skills: skills.select { |skill| skill[:importance] == 'preferred' }.map { |skill| skill[:name] } }
    end

    def self.job_flags(job, user)
      return { saved: false, applied: false } unless user

      { saved: !DB[:saved_jobs][job_id: job.id, user_id: user[:id]].nil?, applied: !DB[:applications][job_id: job.id, user_id: user[:id]].nil? }
    end

    def self.list(request, manage: false, saved: false)
      page = request.page
      user = listing_user(request, manage, saved)
      scope = listing_scope(user, manage, saved)
      input = listing_input(request)
      scope = filter_jobs(scope, input, manage)
      jobs = scope.order(Sequel.desc(:created_at), Sequel.desc(:id)).limit(page[:limit], page[:offset])
      { jobs: jobs.all.map { |job| job_hash(job, user: user, private: manage) }, total: scope.count, limit: page[:limit], offset: page[:offset] }
    end

    def self.listing_user(request, manage, saved)
      return Auth.require_user!(request, 'employer', 'admin') if manage
      return Auth.require_user!(request, 'candidate') if saved

      Auth.user(request)
    end

    def self.listing_scope(user, manage, saved)
      scope = if manage
                managed_jobs(user)
              else
                saved ? Job.where(id: DB[:saved_jobs].where(user_id: user[:id]).select(:job_id)) : Job.live
              end
      saved ? scope.where(status: %w[published closed expired]) : scope
    end

    def self.listing_input(request)
      input = request.input.permit(**LIST_FIELDS)
      [:min_salary, :company_id].each { |key| parse_filter_integer(request, input, key) if input.key?(key) }
      input
    end

    def self.parse_filter_integer(request, input, key)
      return input.delete(key) if input[key] == ''

      bounds = key == :company_id ? { min: 1, max: 1_000_000_000 } : { min: 0, max: 1_000_000 }
      input[key] = request.input.integer(key, default: 0, **bounds)
    end
  end
end
