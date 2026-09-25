# frozen_string_literal: true

module SampleApp33
  class Simulation
    attr_reader :ledger, :tasks, :opening, :remaining

    def initialize(manifest, state = {})
      @map = manifest
      @opening = state.fetch(:opening, manifest[:battery][:initial_units])
      @windows = manifest[:windows].to_h { |w| [w[:load_id], w] }
      @remaining = state[:remaining] || manifest[:loads].select { |l| l[:kind] == 'flexible' }.to_h { |l| [l[:key], @windows.fetch(l[:id])[:energy_units]] }
      @loads = manifest[:loads].sort_by { |l| [l[:priority], l[:key]] }
    end

    def advance(number)
      @number = number
      @ledger = generation_entries(number)
      generation = ledger.sum { |row| row[:supplied] }
      requests = @loads.to_h { |load| [load[:key], requested(load, number)] }
      demand = requests.values.sum
      flow = BatteryFlow.new(@map, @opening, generation, demand).resolve(@map[:schedules].find { |s| s[:interval] == number }, number)
      available = generation + flow[:discharge_output] - flow[:charge_input]
      delivered = allocate(requests, available)
      @tasks = task_entries
      result = totals(generation, demand, delivered, available, flow)
      @opening = result[:closing]
      result
    end

    def generation_entries(number)
      @map[:generators].map do |generator|
        profile = @map[:profiles].find { |p| p[:generator_id] == generator[:id] }
        { kind: 'generator', key: generator[:key], label: generator[:name], requested: 0, supplied: JSON.parse(profile[:units])[number],
          delivered: 0, unmet: 0, notes: 'Frozen hourly generation profile.' }
      end
    end

    def requested(load, number)
      return JSON.parse(load[:units])[number] if load[:kind] == 'fixed'

      window = @windows.fetch(load[:id])
      number.between?(window[:scheduled_start], window[:latest]) ? @remaining.fetch(load[:key]) : 0
    end

    def allocate(requests, available)
      @loads.sum do |load|
        demand = requests.fetch(load[:key])
        served = [demand, available].min
        available -= served
        ledger << { kind: 'load', key: load[:key], label: load[:name], requested: demand, supplied: 0, delivered: served, unmet: demand - served,
                    notes: load_note(load) }
        served
      end
    end

    def load_note(load)
      return 'Unserved fixed demand is unmet in this hour.' if load[:kind] == 'fixed'

      'Partial task progress carries inside its window; remaining energy is counted unmet once at its deadline.'
    end

    def task_entries
      @loads.select { |load| load[:kind] == 'flexible' }.map do |load|
        row = ledger.find { |entry| entry[:kind] == 'load' && entry[:key] == load[:key] }
        before = @remaining.fetch(load[:key])
        @remaining[load[:key]] -= row[:delivered]
        status, reason = task_status(@windows.fetch(load[:id]), @remaining[load[:key]], row[:delivered])
        { task_key: load[:key], opening_remaining: before, delivered: row[:delivered], remaining: @remaining[load[:key]], status: status, reason: reason }
      end
    end

    def task_status(window, remaining, delivered)
      return ['completed', 'All required energy was delivered within the configured task window.'] if remaining.zero?
      return ['deferred', 'Waiting until the configured scheduled start; no energy is consumed.'] if @number < window[:scheduled_start]
      return ['expired', 'The deadline has passed with required energy still unmet.'] if @number >= window[:latest]
      return ['working', 'Partial energy delivered; remaining work can continue before the deadline.'] if delivered.positive?

      ['pending', 'Eligible now, but higher-priority loads or limited energy left no task progress.']
    end

    def totals(generation, demand, delivered, available, flow)
      result = flow.merge(number: @number, opening: @opening, generation: generation, requested: demand, delivered: delivered,
                          curtailment: available - delivered, fixed_unmet: fixed_unmet, task_unmet: deadline_unmet)
      unless result[:opening] + generation == delivered + result[:loss] + result[:curtailment] + result[:closing]
        raise MK::Conflict, 'Energy accounting did not balance. No interval was saved.'
      end

      result
    end

    def fixed_unmet
      keys = @loads.select { |load| load[:kind] == 'fixed' }.map { |load| load[:key] }
      ledger.select { |row| row[:kind] == 'load' && keys.include?(row[:key]) }.sum { |row| row[:unmet] }
    end

    def deadline_unmet
      @loads.select { |load| load[:kind] == 'flexible' && @windows.fetch(load[:id])[:latest] == @number }.sum { |load| @remaining.fetch(load[:key]) }
    end
  end
end
