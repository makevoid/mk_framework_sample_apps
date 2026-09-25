# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/worlds'
require_relative 'models/hex_cells'
require_relative 'models/factions'
require_relative 'models/atlas_drafts'
require_relative 'models/terrain_revisions'
require_relative 'models/settlements'
require_relative 'models/road_segments'
require_relative 'models/river_segments'
require_relative 'models/territory_drafts'
require_relative 'models/historical_events'
require_relative 'models/change_proposals'
require_relative 'models/era_snapshots'
require_relative 'output'
require_relative 'catalog'
require_relative 'geometry'
require_relative 'validation'
require_relative 'rivers'
require_relative 'eras'
require_relative 'proposals'
require_relative 'atlas'

module SampleApp30
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp30, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :worlds, only: [:index, :show, :create, :update, :delete]
      resources :hex_cells, only: [:index, :show]
      resources :factions, only: [:index, :show, :create]
      resources :atlas_drafts, only: [:index, :show, :create, :update, :delete]
      resources :terrain_revisions, only: [:index, :show]
      resources :settlements, only: [:index, :show, :create, :update, :delete]
      resources :road_segments, only: [:index, :show, :create, :update, :delete]
      resources :river_segments, only: [:index, :show, :create, :update, :delete]
      resources :territory_drafts, only: [:index, :show, :create, :update, :delete]
      resources :historical_events, only: [:index, :show, :create, :update, :delete]
      resources :change_proposals, only: [:index, :show, :create]
      resources :era_snapshots, only: [:index, :show]
      resources :atlas, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
