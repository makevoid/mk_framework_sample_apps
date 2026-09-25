# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'output'
require_relative 'auth'
require_relative 'upload_store'
require_relative 'domain'
# Namespace for sample 18 and its API components.
module SampleApp18
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp18, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: %w[email password data api_key notes]
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        upload = Domain.visible_upload(r, id) or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff' }, [upload[:data].to_s]]
      end
      nil
    end
    resource_routes do
      resources :requests, only: [:index, :show, :create, :update, :delete]
      resources :votes, only: [:create, :delete]
      resources :comments, only: [:create, :update, :delete]
      resources :merges, only: [:create]
      resources :releases, only: [:index, :show, :create, :update, :delete]
      resources :catalog, only: [:index]
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
      resources :uploads, only: [:create]
    end
  end
  App.boot!
end
