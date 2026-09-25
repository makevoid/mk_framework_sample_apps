# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/entry'
require_relative 'admin_auth'
require_relative 'upload_store'
require_relative 'publishing'
# Namespace for sample 10 and its API components.
module SampleApp10
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp10, legacy_post_routes: false, max_body_bytes: 8_000_000
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      if r.path.start_with?('/admin_') || r.path == '/uploads'
        AdminAuth.require_session!(r) unless r.path == '/admin_sessions' && r.post?
        AdminAuth.require_json!(r) unless r.get? || r.head?
      end
    end
    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        upload = DB[:uploads][id: id] or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff', 'cache-control' => 'private, max-age=3600' }, [upload[:data].to_s]]
      end
      nil
    end
    resource_routes do
      resources :entries, only: [:index, :show]
      resources :admin_entries
      resources :admin_sessions, only: [:index, :create, :delete]
      resources :catalog, only: [:index]
      resources :uploads, only: [:create]
    end
  end
  App.boot!
end
