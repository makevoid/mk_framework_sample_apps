# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/gardens'
require_relative 'models/bed_cells'
require_relative 'models/seasons'
require_relative 'models/households'
require_relative 'models/applications'
require_relative 'models/allocation_drafts'
require_relative 'models/plot_assignments'
require_relative 'models/crop_families'
require_relative 'models/rotation_rules'
require_relative 'models/planting_plans'
require_relative 'models/water_quotas'
require_relative 'models/water_reservations'
require_relative 'models/usage_entries'
require_relative 'models/allocation_snapshots'
require_relative 'output'
require_relative 'catalog'
require_relative 'validation'
require_relative 'plots'
require_relative 'rotation'
require_relative 'publication'
require_relative 'water'
require_relative 'garden_desk'

module SampleApp29
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp29, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :gardens, only: [:index, :show, :create, :update, :delete]
      resources :bed_cells, only: [:index, :show, :update]
      resources :seasons, only: [:index, :show, :create, :update, :delete]
      resources :households, only: [:index, :show, :create, :update, :delete]
      resources :applications, only: [:index, :show, :create, :update, :delete]
      resources :allocation_drafts, only: [:index, :show, :create, :update, :delete]
      resources :plot_assignments, only: [:index, :show, :create, :update, :delete]
      resources :crop_families, only: [:index, :show, :create, :update, :delete]
      resources :rotation_rules, only: [:index, :show, :create, :update, :delete]
      resources :planting_plans, only: [:index, :show, :create, :update, :delete]
      resources :water_quotas, only: [:index, :show, :create, :update, :delete]
      resources :water_reservations, only: [:index, :show]
      resources :usage_entries, only: [:index, :show]
      resources :allocation_snapshots, only: [:index, :show]
      resources :garden_desk, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
