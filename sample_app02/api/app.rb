# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/todo'
require_relative 'models/checkin'

module SampleApp2
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp2, legacy_post_routes: true

    resource_routes do
      resources :todos, singular: 'todo'
      resources :checkins, singular: 'checkin', only: [:index, :create, :delete]
    end
  end

  App.boot!
end
