# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/research_trees'
require_relative 'models/people'
require_relative 'models/names'
require_relative 'models/events'
require_relative 'models/participations'
require_relative 'models/sources'
require_relative 'models/excerpts'
require_relative 'models/relationship_claims'
require_relative 'models/claim_evidence'
require_relative 'models/review_decisions'
require_relative 'models/identity_merge_proposals'
require_relative 'models/merge_events'
require_relative 'models/tree_snapshots'
require_relative 'output'
require_relative 'catalog'
require_relative 'identity'
require_relative 'ancestry'
require_relative 'evidence'
require_relative 'workflow'
require_relative 'atlas'

module SampleApp25
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp25, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :research_trees, only: [:index, :show, :create, :update, :delete]
      resources :people, only: [:index, :show, :create, :update, :delete]
      resources :names, only: [:index, :show]
      resources :events, only: [:index, :show, :create, :update, :delete]
      resources :participations, only: [:index, :show]
      resources :sources, only: [:index, :show, :create, :update, :delete]
      resources :excerpts, only: [:index, :show, :create, :update]
      resources :relationship_claims, only: [:index, :show]
      resources :claim_evidence, only: [:index, :show]
      resources :review_decisions, only: [:index, :show]
      resources :identity_merge_proposals, only: [:index, :show]
      resources :merge_events, only: [:index, :show]
      resources :tree_snapshots, only: [:index, :show]
      resources :atlas, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
