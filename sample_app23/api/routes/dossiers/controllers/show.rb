# frozen_string_literal: true

module SampleApp23
  class DossiersShowController < MK::Controller
    route do |r|
      Matchday.dossier(r.path_params[:id])
    end
  end
end
