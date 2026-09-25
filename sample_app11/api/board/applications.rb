# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp11
  # Applications operations for board.
  module Board
    def self.application_scope(user)
      scope = DB[:applications]
      return scope if user[:role] == 'admin'

      user[:role] == 'employer' ? scope.where(job_id: managed_jobs(user).select(:id)) : scope.where(user_id: user[:id])
    end

    def self.application_hash(application)
      user = DB[:users][id: application[:user_id]]
      job = Job[application[:job_id]]
      application.merge(candidate: user.slice(:name, :email), job_title: job.title, company_name: DB[:companies][id: job.company_id][:name])
    end

    def self.apply(request)
      user = Auth.require_user!(request, 'candidate')
      input = request.input.permit(job_id: Integer, introduction: String, portfolio_url: String)
      introduction = input.fetch(:introduction, '').strip
      url = input.fetch(:portfolio_url, '').strip
      raise MK::ValidationError, 'Write an introduction of 20–5000 characters and use a valid portfolio URL' unless (20..5000).cover?(introduction.length) && safe_url?(url)

      DB.transaction(mode: :immediate) do
        job = Job.live[id: input[:job_id]] or raise MK::Conflict, 'This job is no longer accepting applications'
        id = DB[:applications].insert(job_id: job.id, user_id: user[:id], introduction: introduction, portfolio_url: url, created_at: Time.now.utc)
        { application: application_hash(DB[:applications][id: id]) }
      end
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'You have already applied to this role'
    end
  end
end
