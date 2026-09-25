# frozen_string_literal: true

module SampleApp11
  # Handles companies requests for the show action.
  class CompaniesShowController < MK::Controller
    route do |r|
      company = DB[:companies][id: r.path_params[:id]] or raise MK::NotFound
      { company: company.reject { |key, _value| key == :owner_id }.merge(open_jobs: Job.live.where(company_id: company[:id]).count) }
    end
  end
end
