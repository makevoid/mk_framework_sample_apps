# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/job'
require_relative 'auth'
require_relative 'board'
require_relative 'upload_store'
# Namespace for sample 11 and its API components.
module SampleApp11
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp11, legacy_post_routes: false, max_body_bytes: 8_000_000, filter_parameters: %w[email introduction portfolio_url]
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
      resources :jobs, only: [:index, :show]
      resources :companies, only: [:index, :show]
      resources :catalog, only: [:index]
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
      resources :manage_jobs, only: [:index, :show, :create, :update]
      resources :manage_companies, only: [:index, :update]
      resources :applications, only: [:index, :create, :update]
      resources :saved_jobs, only: [:index, :create, :delete]
      resources :uploads, only: [:create]
    end
  end
  App.boot!
end
