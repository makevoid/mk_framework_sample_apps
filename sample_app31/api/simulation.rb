# frozen_string_literal: true

module SampleApp31
  class Simulation
    attr_reader :ledger, :flows, :storages, :shortages

    def initialize(manifest, opening, inputs)
      @map = manifest
      @opening = opening
      @inputs = inputs
      @available = manifest[:nodes].to_h { |n| [n[:id], 0] }
      @ledger = []
      @flows = []
      @storages = []
      @shortages = []
    end

    def advance
      @map[:order].each { |id| resolve(@map[:nodes].find { |n| n[:id] == id }) }
      totals = [:opening, :inflow, :delivered, :lost, :spilled, :closing, :shortage].to_h { |key| [key, ledger.sum { |row| row[key] }] }
      unless totals[:opening] + totals[:inflow] == totals[:delivered] + totals[:lost] + totals[:spilled] + totals[:closing]
        raise MK::Conflict, 'Water accounting did not balance. No turn was saved.'
      end

      totals.merge(ledger: JSON.generate(ledger))
    end

    def resolve(node)
      storage = @map[:reservoirs].find { |r| r[:node_id] == node[:id] }
      row = initial_ledger(node)
      available = row[:received] + row[:opening] + row[:inflow]
      available = consume(node, row, available) if node[:kind] == 'consumer'
      available = distribute(node, row, available)
      row[:closing] = storage ? [available, storage[:capacity]].min : 0
      row[:spilled] = available - row[:closing]
      storages << { node_key: node[:key], opening: row[:opening], closing: row[:closing] } if storage
      ledger << row
    end

    def initial_ledger(node)
      { key: node[:key], received: @available[node[:id]], opening: @opening.fetch(node[:key], 0),
        inflow: node[:kind] == 'source' ? @inputs.fetch(node[:key]) : 0,
        delivered: 0, lost: 0, spilled: 0, closing: 0, shortage: 0, sent: 0 }
    end

    def consume(node, row, available)
      demand = @map[:demands].find { |d| d[:node_id] == node[:id] }[:units]
      row[:delivered] = [available, demand].min
      row[:shortage] = demand - row[:delivered]
      shortages << { node_key: node[:key], demand: demand, delivered: row[:delivered], unmet: row[:shortage] } if row[:shortage].positive?
      available - row[:delivered]
    end

    def distribute(node, row, available)
      edges = @map[:channels].select { |e| e[:from_node_id] == node[:id] }
      edges = prioritized(edges)
      edges.each do |edge|
        sent = [available, edge[:capacity]].min
        lost = sent * edge[:loss_pct] / 100
        @available[edge[:to_node_id]] += sent - lost
        available -= sent
        row[:sent] += sent
        row[:lost] += lost
        flows << { channel_id: edge[:id], sent: sent, received: sent - lost, lost: lost }
      end
      available
    end

    def prioritized(edges)
      edges.sort_by do |edge|
        priority = @map[:allocations].find { |a| a[:channel_id] == edge[:id] }&.fetch(:priority) || 50
        destination = @map[:nodes].find { |n| n[:id] == edge[:to_node_id] }[:key]
        [priority, destination]
      end
    end
  end
end
