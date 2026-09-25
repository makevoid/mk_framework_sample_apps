# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/worlds'
require_relative 'models/habitat_cells'
require_relative 'models/species'
require_relative 'models/feeding_rules'
require_relative 'models/rule_revisions'
require_relative 'models/scenario_snapshots'
require_relative 'models/runs'
require_relative 'models/interventions'
require_relative 'models/turn_states'
require_relative 'models/population_events'
require_relative 'output'
require_relative 'catalog'
require_relative 'scenario'
require_relative 'simulation'
require_relative 'run_flow'
require_relative 'observatory'

module SampleApp28
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp28, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :worlds, only: [:index, :show, :create, :update, :delete]
      resources :habitat_cells, only: [:index, :show, :update]
      resources :species, only: [:index, :show, :create, :update, :delete]
      resources :feeding_rules, only: [:index, :show, :create, :update, :delete]
      resources :rule_revisions, only: [:index, :show, :create]
      resources :scenario_snapshots, only: [:index, :show]
      resources :runs, only: [:index, :show]
      resources :interventions, only: [:index, :show]
      resources :turn_states, only: [:index, :show]
      resources :population_events, only: [:index, :show]
      resources :observatory, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
