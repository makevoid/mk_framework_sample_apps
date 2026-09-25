# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/todo'

module SampleApp3
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp3, legacy_post_routes: true

    resource_routes do
      resources :todos, singular: 'todo'
    end
  end

  App.boot!
end
