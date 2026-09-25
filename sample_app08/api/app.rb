# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/product'
require_relative 'models/cart_item'
require_relative 'upload_store'

# Namespace for sample 8 and its API components.
module SampleApp8
  # Configures and boots this sample’s API routes.
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp8, legacy_post_routes: false, max_body_bytes: 8_000_000

    route do |r|
      r.get 'uploads', /([a-f0-9]{32})/ do |id|
        upload = DB[:uploads][id: id] or raise MK::NotFound
        r.halt [200, { 'content-type' => upload[:content_type], 'x-content-type-options' => 'nosniff', 'cache-control' => 'public, max-age=31536000, immutable' },
                [upload[:data].to_s]]
      end
      nil
    end

    resource_routes do
      resources :products, singular: 'product'
      resources :cart, only: [:index]
      resources :cart_items, only: [:create, :update, :delete]
      resources :uploads, only: [:create]
    end
  end

  App.boot!
end
