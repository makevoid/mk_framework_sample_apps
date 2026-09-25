# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/projects'
require_relative 'models/sites'
require_relative 'models/route_definitions'
require_relative 'models/survey_protocols'
require_relative 'models/visits'
require_relative 'models/effort_records'
require_relative 'models/encounters'
require_relative 'models/taxon_labels'
require_relative 'models/identification_proposals'
require_relative 'models/review_decisions'
require_relative 'models/duplicate_groups'
require_relative 'models/duplicate_members'
require_relative 'models/photos'
require_relative 'models/summary_snapshots'
require_relative 'output'
require_relative 'catalog'
require_relative 'validation'
require_relative 'visits'
require_relative 'evidence'
require_relative 'identifications'
require_relative 'duplicates'
require_relative 'summaries'
require_relative 'atlas'
require_relative 'upload_store'
require_relative 'actions'
module SampleApp32
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp32, legacy_post_routes: true, max_body_bytes: 8_000_000, filter_parameters: ['data', 'api_key']
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes.' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    route do |r|
      r.get 'photo_files', Integer do |id|
        photo = UploadStore.file(id)
        r.halt [200, { 'content-type' => photo[:content_type], 'x-content-type-options' => 'nosniff' }, [photo[:data].to_s]]
      end
      nil
    end
    resource_routes do
      resources :projects, only: [:index, :show, :create, :update, :delete]
      resources :sites, only: [:index, :show, :create, :update, :delete]
      resources :route_definitions, only: [:index, :show, :create, :update, :delete]
      resources :survey_protocols, only: [:index, :show, :create]
      resources :visits, only: [:index, :show, :create, :update, :delete]
      resources :effort_records, only: [:index, :show, :create, :update, :delete]
      resources :encounters, only: [:index, :show, :create, :update, :delete]
      resources :taxon_labels, only: [:index, :show, :create]
      resources :identification_proposals, only: [:index, :show, :create]
      resources :review_decisions, only: [:index, :show]
      resources :duplicate_groups, only: [:index, :show]
      resources :duplicate_members, only: [:index, :show]
      resources :photos, only: [:index, :show, :create]
      resources :summary_snapshots, only: [:index, :show]
      resources :field_atlas, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
