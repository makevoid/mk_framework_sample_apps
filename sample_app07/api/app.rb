# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/card'
require_relative 'models/comment'

# Namespace for sample 7 and its API components.
module SampleApp7
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp7, legacy_post_routes: true

    resource_routes do
      resources :board, only: [:index]
      resources :cards do
        member :move, via: :patch
        resources :comments
      end
      resources :comments, only: [:show, :update, :delete]
    end
  end

  App.boot!
end
