# frozen_string_literal: true

module SampleApp11
  # Handles companies requests for the index action.
  class CompaniesIndexController < MK::Controller
    route do |r|
      page = r.page
      scope = DB[:companies]
      { companies: scope.order(:name).limit(page[:limit], page[:offset]).all.map do |c|
        c.reject do |k, _v|
          k == :owner_id
        end.merge(open_jobs: Job.live.where(company_id: c[:id]).count)
      end, total: scope.count }
    end
  end
end
