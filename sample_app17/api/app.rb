# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/group'
require_relative 'output'
require_relative 'auth'
require_relative 'ledger'
require_relative 'upload_store'
# Namespace for sample 17 and its API components.
module SampleApp17
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp17, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: %w[email password description data]
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        Auth.require_user!(r)
        upload = DB[:uploads][id: id, user_id: Auth.user(r)[:id]] or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff' }, [upload[:data].to_s]]
      end
      nil
    end
    resource_routes do
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
      resources :uploads, only: [:create]
      resources :groups, only: [:index, :show, :create, :update, :delete]
      resources :participants, only: [:create, :delete]
      resources :expenses, only: [:create, :update, :delete]
      resources :reimbursements, only: [:create, :delete]
      resources :catalog, only: [:index]
      resources :groups, only: [] do
        resources :expenses, only: [:create]
        resources :participants, only: [:create]
        resources :reimbursements, only: [:create]
      end
    end
  end
  App.boot!
end
