# frozen_string_literal: true

module SampleApp11
  # Handles applications requests for the index action.
  class ApplicationsIndexController < MK::Controller
    route do |r|
      user = Auth.require_user!(r)
      page = r.page
      scope = Board.application_scope(user)
      { applications: scope.order(Sequel.desc(:created_at), Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map { |a| Board.application_hash(a) }, total: scope.count }
    end
  end
end
