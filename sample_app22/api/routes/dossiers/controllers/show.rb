# frozen_string_literal: true

module SampleApp22
  class DossiersShowController < MK::Controller
    route do |r|
      Desk.dossier(r.path_params[:id])
    end
  end
end
