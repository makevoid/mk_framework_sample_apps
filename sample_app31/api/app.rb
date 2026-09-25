# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/networks'
require_relative 'models/scenario_revisions'
require_relative 'models/water_nodes'
require_relative 'models/channels'
require_relative 'models/reservoirs'
require_relative 'models/demand_profiles'
require_relative 'models/allocation_rules'
require_relative 'models/simulation_runs'
require_relative 'models/turn_inputs'
require_relative 'models/flow_entries'
require_relative 'models/storage_states'
require_relative 'models/shortage_events'
require_relative 'output'
require_relative 'catalog'
require_relative 'topology'
require_relative 'validation'
require_relative 'scenario'
require_relative 'simulation'
require_relative 'run_flow'
require_relative 'desk'
module SampleApp31
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp31, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :networks, only: [:index, :show, :create, :update, :delete]
      resources :scenario_revisions, only: [:index, :show, :create, :update, :delete]
      resources :water_nodes, only: [:index, :show, :create, :update, :delete]
      resources :channels, only: [:index, :show, :create, :update, :delete]
      resources :reservoirs, only: [:index, :show, :create, :update, :delete]
      resources :demand_profiles, only: [:index, :show, :create, :update, :delete]
      resources :allocation_rules, only: [:index, :show, :create, :update, :delete]
      resources :simulation_runs, only: [:index, :show]
      resources :turn_inputs, only: [:index, :show]
      resources :flow_entries, only: [:index, :show]
      resources :storage_states, only: [:index, :show]
      resources :shortage_events, only: [:index, :show]
      resources :water_desk, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
