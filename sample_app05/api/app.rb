# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/card'
require_relative 'models/comment'

# Namespace for sample 5 and its API components.
module SampleApp5
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp5, legacy_post_routes: true

    resource_routes do
      resources :cards do
        resources :comments
      end
      resources :deliveries, only: [:create]
      resources :comments, only: [:show, :update, :delete]
    end
  end

  App.boot!
end
