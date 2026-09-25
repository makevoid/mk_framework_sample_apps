# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/editions'
require_relative 'models/sections'
require_relative 'models/pitches'
require_relative 'models/stories'
require_relative 'models/revisions'
require_relative 'models/claims'
require_relative 'models/sources'
require_relative 'models/claim_sources'
require_relative 'models/findings'
require_relative 'models/media_assets'
require_relative 'models/permissions'
require_relative 'models/page_slots'
require_relative 'models/snapshots'
require_relative 'models/corrections'
require_relative 'models/audit_events'
require_relative 'output'
require_relative 'catalog'
require_relative 'workflow'
require_relative 'desk'

module SampleApp22
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp22, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :editions, only: [:index, :show, :create, :update, :delete]
      resources :sections, only: [:index, :show, :create, :update, :delete]
      resources :pitches, only: [:index, :show, :create, :update, :delete]
      resources :stories, only: [:index, :show]
      resources :revisions, only: [:index, :show]
      resources :claims, only: [:index, :show]
      resources :sources, only: [:index, :show, :create, :update, :delete]
      resources :claim_sources, only: [:index, :show]
      resources :findings, only: [:index, :show]
      resources :media_assets, only: [:index, :show]
      resources :permissions, only: [:index, :show]
      resources :page_slots, only: [:index, :show]
      resources :snapshots, only: [:index, :show]
      resources :corrections, only: [:index, :show]
      resources :audit_events, only: [:index, :show]
      resources :actions, only: [:create]
      resources :desk, only: [:index]
      resources :dossiers, only: [:show]
    end
  end
  App.boot!
end
