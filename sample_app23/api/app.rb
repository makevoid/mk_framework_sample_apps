# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/competitions'
require_relative 'models/stages'
require_relative 'models/teams'
require_relative 'models/players'
require_relative 'models/memberships'
require_relative 'models/venues'
require_relative 'models/availability_windows'
require_relative 'models/fixtures'
require_relative 'models/lineup_entries'
require_relative 'models/result_submissions'
require_relative 'models/disputes'
require_relative 'models/result_decisions'
require_relative 'models/bracket_slots'
require_relative 'models/competition_reviews'
require_relative 'models/activity_events'
require_relative 'output'
require_relative 'catalog'
require_relative 'operations'
require_relative 'standings'
require_relative 'matchday'

module SampleApp23
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp23, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :competitions, only: [:index, :show, :create, :update, :delete]
      resources :stages, only: [:index, :show, :create, :update, :delete]
      resources :teams, only: [:index, :show, :create, :update, :delete]
      resources :players, only: [:index, :show, :create, :update, :delete]
      resources :memberships, only: [:index, :show, :create, :update, :delete]
      resources :venues, only: [:index, :show, :create, :update, :delete]
      resources :availability_windows, only: [:index, :show, :create, :update, :delete]
      resources :fixtures, only: [:index, :show]
      resources :lineup_entries, only: [:index, :show]
      resources :result_submissions, only: [:index, :show]
      resources :disputes, only: [:index, :show]
      resources :result_decisions, only: [:index, :show]
      resources :bracket_slots, only: [:index, :show]
      resources :competition_reviews, only: [:index, :show]
      resources :activity_events, only: [:index, :show]
      resources :actions, only: [:create]
      resources :matchday, only: [:index]
      resources :dossiers, only: [:show]
    end
  end
  App.boot!
end
