# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/rounds'
require_relative 'models/project_proposals'
require_relative 'models/cost_revisions'
require_relative 'models/eligibility_decisions'
require_relative 'models/participant_accounts'
require_relative 'models/auth_sessions'
require_relative 'models/ballot_drafts'
require_relative 'models/submitted_ballots'
require_relative 'models/ballot_choices'
require_relative 'models/rule_snapshots'
require_relative 'models/ballot_decisions'
require_relative 'models/count_runs'
require_relative 'models/allocation_entries'
require_relative 'models/result_snapshots'
require_relative 'output'
require_relative 'auth'
require_relative 'catalog'
require_relative 'voting'
require_relative 'counting'
require_relative 'board'

module SampleApp27
  class App < MK::Application
    plugin :cookies
    configure root: ROOT, namespace: ::SampleApp27, legacy_post_routes: true, filter_parameters: ['password', 'email', 'token']
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :rounds, only: [:index, :show, :create, :update, :delete]
      resources :project_proposals, only: [:index, :show, :create, :update, :delete]
      resources :cost_revisions, only: [:index, :show, :create]
      resources :eligibility_decisions, only: [:index, :show, :create]
      resources :rule_snapshots, only: [:index, :show]
      resources :count_runs, only: [:index, :show]
      resources :allocation_entries, only: [:index, :show]
      resources :result_snapshots, only: [:index, :show]
      resources :board, only: [:index]
      resources :actions, only: [:create]
      resources :sessions, only: [:index, :create, :delete]
      resources :accounts, only: [:create]
    end
  end
  App.boot!
end
