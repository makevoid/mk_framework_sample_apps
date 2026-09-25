# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/vehicle'
require_relative 'models/reservation'
require_relative 'admin_auth'

# Namespace for sample 9 and its API components.
module SampleApp9
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp9, legacy_post_routes: false, filter_parameters: %w[name email phone]

    before_request do |r|
      if r.path.start_with?('/admin_')
        r.response['cache-control'] = 'no-store'
        r.response['vary'] = 'Cookie'
        AdminAuth.require_session!(r) unless r.path == '/admin_sessions' && r.post?
      end
    end

    resource_routes do
      resources :vehicles, singular: 'vehicle'
      resources :reservations, only: [:create]
      resources :admin_sessions, only: [:create, :delete]
      resources :admin_reservations, only: [:index]
    end
  end

  App.boot!
end
