# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp11
  # Job writes operations for board.
  module Board
    def self.save_job(request, id: nil)
      user = Auth.require_user!(request, 'employer', 'admin')
      input = request.input.permit(**JOB_FIELDS)
      skills = extract_skills(input)
      normalize_expiry!(input) if input[:expires_at]
      DB.transaction(mode: :immediate) { save_job_record(user, input, id, skills) }
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new('Please check the job', details: err.model.errors)
    end

    def self.extract_skills(input)
      skill_sets = {}
      [:required_skills, :preferred_skills].each do |field|
        next unless input.key?(field)

        values = input.delete(field)
        raise MK::BadRequest, 'Use up to 12 skills of 1–40 characters' unless values.length <= 12 && values.all? { |value| valid_skill?(value) }

        skill_sets[field] = values.map { |value| value.strip.downcase }.uniq
      end
      skill_sets
    end

    def self.normalize_expiry!(input)
      input[:expires_at] = parse_expiry(input[:expires_at])
      raise MK::ValidationError, 'Expiry must be today or later' if input[:expires_at] < Date.today && input[:status] != 'expired'
    end

    def self.parse_expiry(value)
      Date.iso8601(value)
    rescue StandardError
      raise MK::ValidationError, 'Use a valid expiry date'
    end

    def self.save_job_record(user, input, record_id, skills)
      job = record_id ? (managed_jobs(user)[id: record_id] or raise MK::NotFound) : Job.new(status: 'draft', expires_at: Date.today + 30, review_note: '')
      enforce_employer_input!(job, user, input) unless user[:role] == 'admin'
      raise MK::ValidationError, 'Choose an existing company' unless DB[:companies][id: input.fetch(:company_id, job.company_id)]

      job.set(input).save
      skills.each { |field, names| replace_job_skills(job, field, names) }
      { job: job_hash(job, user: user, private: true) }
    end

    def self.enforce_employer_input!(job, user, input)
      raise MK::Forbidden, 'Only an administrator can publish or reject a listing' if input[:status] && !%w[draft pending closed].include?(input[:status])

      input.delete(:review_note)
      company = DB[:companies][owner_id: user[:id]] or raise MK::Forbidden
      input[:company_id] = company[:id]
      input[:status] = 'pending' if job.status == 'published' && !%w[draft closed].include?(input[:status])
      input[:review_note] = '' if input[:status] == 'pending'
    end

    def self.replace_job_skills(job, field, names)
      importance = field == :required_skills ? 'required' : 'preferred'
      DB[:job_skills].where(job_id: job.id, importance: importance).delete
      names.each do |name|
        skill_id = DB[:skills].where(name: name).get(:id) || DB[:skills].insert(name: name)
        DB[:job_skills].where(job_id: job.id, skill_id: skill_id).delete
        DB[:job_skills].insert(job_id: job.id, skill_id: skill_id, importance: importance)
      end
    end

    def self.valid_skill?(value)
      value.is_a?(String) && (1..40).cover?(value.strip.length)
    end
  end
end
