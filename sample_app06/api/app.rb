# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/weather'

# Namespace for sample 6 and its API components.
module SampleApp6
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    def self.api_key = ENV['OPENWEATHERMAP_API_KEY']

    configure root: ROOT, namespace: ::SampleApp6, legacy_post_routes: true

    resource_routes do
      resources :weather, only: [:index, :show], param: :location
    end
  end

  App.boot!
end
