# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/games'
require_relative 'models/ruleset_revisions'
require_relative 'models/component_definitions'
require_relative 'models/component_revisions'
require_relative 'models/prototype_manifests'
require_relative 'models/scenarios'
require_relative 'models/test_questions'
require_relative 'models/sessions'
require_relative 'models/seats'
require_relative 'models/turn_events'
require_relative 'models/score_entries'
require_relative 'models/observations'
require_relative 'models/session_amendments'
require_relative 'output'
require_relative 'catalog'
require_relative 'manifest'
require_relative 'session_flow'
require_relative 'amendment'
require_relative 'workbench'

module SampleApp26
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp26, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :games, only: [:index, :show, :create, :update, :delete]
      resources :ruleset_revisions, only: [:index, :show, :create]
      resources :component_definitions, only: [:index, :show, :create, :update, :delete]
      resources :component_revisions, only: [:index, :show, :create]
      resources :prototype_manifests, only: [:index, :show]
      resources :scenarios, only: [:index, :show, :create, :update, :delete]
      resources :test_questions, only: [:index, :show, :create, :update, :delete]
      resources :sessions, only: [:index, :show]
      resources :seats, only: [:index, :show]
      resources :turn_events, only: [:index, :show]
      resources :score_entries, only: [:index, :show]
      resources :observations, only: [:index, :show]
      resources :session_amendments, only: [:index, :show]
      resources :workbench, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
