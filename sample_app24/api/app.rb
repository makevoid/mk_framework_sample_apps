# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/sites'
require_relative 'models/trenches'
require_relative 'models/contexts'
require_relative 'models/context_revisions'
require_relative 'models/links'
require_relative 'models/equivalence_proposals'
require_relative 'models/finds'
require_relative 'models/find_locations'
require_relative 'models/photographs'
require_relative 'models/interpretations'
require_relative 'models/review_decisions'
require_relative 'models/archive_snapshots'
require_relative 'output'
require_relative 'stratigraphy'
require_relative 'catalog'
require_relative 'geometry'
require_relative 'field_record'
require_relative 'workflow'

module SampleApp24
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp24, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :sites, only: [:index, :show, :create, :update, :delete]
      resources :trenches, only: [:index, :show, :create, :update, :delete]
      resources :contexts, only: [:index, :show, :create, :update]
      resources :context_revisions, only: [:index, :show]
      resources :links, only: [:index, :show]
      resources :equivalence_proposals, only: [:index, :show]
      resources :finds, only: [:index, :show]
      resources :find_locations, only: [:index, :show]
      resources :photographs, only: [:index, :show]
      resources :interpretations, only: [:index, :show]
      resources :review_decisions, only: [:index, :show]
      resources :archive_snapshots, only: [:index, :show]
      resources :workspace, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
