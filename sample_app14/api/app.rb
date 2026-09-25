# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'output'
require_relative 'models/resource'
require_relative 'auth'
require_relative 'booking'
require_relative 'upload_store'
# Namespace for sample 14 and its API components.
module SampleApp14
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp14, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: %w[email password purpose reason]
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        upload = DB[:uploads][id: id] or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff', 'cache-control' => 'public, max-age=3600' }, [upload[:data].to_s]]
      end
      nil
    end
    resource_routes do
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
      resources :uploads, only: [:create]
      resources :resources, only: [:index, :show] do
        resources :bookings, only: [:create]
      end
      resources :catalog, only: [:index]
      resources :availability, only: [:index]
      resources :bookings, only: [:index, :create, :delete]
      resources :manage_resources, only: [:create, :update]
      resources :blocks, only: [:index, :create, :delete]
    end
  end
  App.boot!
end
