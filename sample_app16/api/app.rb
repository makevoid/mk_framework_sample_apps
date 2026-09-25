# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/event'
require_relative 'output'
require_relative 'auth'
require_relative 'assembly'
require_relative 'upload_store'
# Namespace for sample 16 and its API components.
module SampleApp16
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp16, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: %w[email password description data]
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        upload = DB[:uploads][id: id] or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff' }, [upload[:data].to_s]]
      end
      r.get 'calendar', /([0-9]+)\.ics/ do |id|
        text = Assembly.calendar(id.to_i)
        r.halt [200, { 'content-type' => 'text/calendar; charset=utf-8', 'content-disposition' => 'attachment; filename="assembly.ics"' }, [text]]
      end
      nil
    end
    resource_routes do
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
      resources :uploads, only: [:create]
      resources :events, only: [:index, :show]
      resources :manage_events, only: [:index, :show, :create, :update]
      resources :workshops, only: [:create, :update, :delete]
      resources :registrations, only: [:index, :create, :delete]
      resources :attendees, only: [:index]
      resources :checkins, only: [:update]
      resources :catalog, only: [:index]
      resources :workshops, only: [] do
        resources :registrations, only: [:create]
      end
    end
  end
  App.boot!
end
