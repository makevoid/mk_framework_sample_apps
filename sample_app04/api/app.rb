# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/post'
require_relative 'models/comment'

module SampleApp4
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp4, legacy_post_routes: true

    resource_routes do
      resources :posts, singular: 'post' do
        resources :comments, singular: 'comment'
      end
      resources :comments, singular: 'comment', only: [:show, :update, :delete]
    end
  end

  App.boot!
end
