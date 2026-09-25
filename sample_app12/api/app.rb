# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/listing'
require_relative 'auth'
require_relative 'market'
require_relative 'upload_store'
# Namespace for sample 12 and its API components.
module SampleApp12
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp12, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: %w[email password message reply reason]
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
      resources :catalog, only: [:index]
      resources :listings, only: [:index, :show]
      resources :manage_listings, only: [:index, :show, :create, :update]
      resources :favorites, only: [:index, :create, :delete]
      resources :saved_searches, only: [:index, :create, :delete]
      resources :inquiries, only: [:index, :create, :update]
      resources :reports, only: [:index, :create, :update]
    end
  end
  App.boot!
end
