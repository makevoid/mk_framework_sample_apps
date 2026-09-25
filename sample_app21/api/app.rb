# frozen_string_literal: true

require 'mk_framework/sequel'
require_relative 'database'
require_relative 'models/suppliers'
require_relative 'models/materials'
require_relative 'models/stock_lots'
require_relative 'models/products'
require_relative 'models/components'
require_relative 'models/workstations'
require_relative 'models/work_orders'
require_relative 'models/reservations'
require_relative 'models/operations'
require_relative 'models/production_runs'
require_relative 'models/quality_checks'
require_relative 'models/shipments'
require_relative 'models/audit_events'
require_relative 'output'
require_relative 'catalog'
require_relative 'workflow'

module SampleApp21
  class App < MK::Application
    configure root: ROOT, namespace: ::SampleApp21, legacy_post_routes: true
    before_request do |r|
      r.response['cache-control'] = 'no-store'
      raise MK::BadRequest, 'Use application/json for writes' unless r.get? || r.head? || r.media_type == 'application/json'
    end
    resource_routes do
      resources :suppliers, singular: 'supplier', only: [:index, :show, :create, :update, :delete]
      resources :materials, singular: 'material', only: [:index, :show, :create, :update, :delete]
      resources :stock_lots, singular: 'stockLot', only: [:index, :show]
      resources :products, singular: 'product', only: [:index, :show, :create, :update, :delete]
      resources :components, singular: 'component', only: [:index, :show, :create, :update, :delete]
      resources :workstations, singular: 'workstation', only: [:index, :show, :create, :update, :delete]
      resources :work_orders, singular: 'workOrder', only: [:index, :show, :create, :update, :delete]
      resources :reservations, singular: 'reservation', only: [:index, :show]
      resources :operations, singular: 'operation', only: [:index, :show, :create, :update, :delete]
      resources :production_runs, singular: 'productionRun', only: [:index, :show]
      resources :quality_checks, singular: 'qualityCheck', only: [:index, :show]
      resources :shipments, singular: 'shipment', only: [:index, :show]
      resources :audit_events, singular: 'auditEvent', only: [:index, :show]
      resources :dashboard, only: [:index]
      resources :catalog, only: [:index]
      resources :actions, only: [:create]
    end
  end
  App.boot!
end
