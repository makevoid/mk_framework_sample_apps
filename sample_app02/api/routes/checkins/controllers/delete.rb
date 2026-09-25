# frozen_string_literal: true

module SampleApp2
  class CheckinsDeleteController < MK::Controller
    route do |r|
      Checkin[r.path_params.fetch(:id)] or raise MK::NotFound, 'Check-in not found'
    end
  end
end
