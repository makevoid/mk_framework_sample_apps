# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/neighborhoods'
require_relative 'models/scenario_revisions'
require_relative 'models/generators'
require_relative 'models/supply_profiles'
require_relative 'models/loads'
require_relative 'models/task_windows'
require_relative 'models/battery_definitions'
require_relative 'models/dispatch_policies'
require_relative 'models/battery_schedules'
require_relative 'models/simulation_runs'
require_relative 'models/interval_states'
require_relative 'models/energy_ledger_entries'
require_relative 'models/task_states'
require_relative 'output'
require_relative 'catalog'
require_relative 'validation'
require_relative 'battery_flow'
require_relative 'simulation'
require_relative 'scenario'
require_relative 'run_flow'
require_relative 'desk'
module SampleApp33
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp33, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :neighborhoods, only: [:index, :show, :create, :update, :delete]
      resources :scenario_revisions, only: [:index, :show, :create, :update, :delete]
      resources :generators, only: [:index, :show, :create, :update, :delete]
      resources :supply_profiles, only: [:index, :show, :create, :update, :delete]
      resources :loads, only: [:index, :show, :create, :update, :delete]
      resources :task_windows, only: [:index, :show, :create, :update, :delete]
      resources :battery_definitions, only: [:index, :show, :create, :update, :delete]
      resources :dispatch_policies, only: [:index, :show, :create, :update, :delete]
      resources :battery_schedules, only: [:index, :show, :create, :update, :delete]
      resources :simulation_runs, only: [:index, :show]
      resources :interval_states, only: [:index, :show]
      resources :energy_ledger_entries, only: [:index, :show]
      resources :task_states, only: [:index, :show]
      resources :energy_desk, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
