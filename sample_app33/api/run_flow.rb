# frozen_string_literal: true

module SampleApp33
  module RunFlow
    INPUT = { action: String, id: Integer, version: Integer, title: String }.freeze
    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      Catalog.transaction do
        result = case input[:action]
                 when 'start' then Scenario.start(input)
                 when 'branch' then Scenario.branch(input)
                 when 'advance' then step(active!(input))
                 when 'resolve_day' then resolve_day(input)
                 else raise MK::BadRequest, 'Choose start, branch, advance or resolve_day.'
                 end
        { record: result }
      end
    end

    def self.active!(input)
      run = Catalog.find(:simulation_runs, input[:id])
      Catalog.version!(run, input)
      raise MK::Conflict, 'This complete day is already preserved.' unless run[:status] == 'running' && run[:interval] < 24

      run
    end

    def self.state(run)
      return {} if run[:interval].zero?

      previous = DB[:interval_states][run_id: run[:id], number: run[:interval] - 1]
      { opening: previous[:closing], remaining: Catalog.rows(:task_states, interval_id: previous[:id]).to_h { |task| [task[:task_key], task[:remaining]] } }
    end

    def self.step(run)
      simulation = Simulation.new(JSON.parse(run[:manifest], symbolize_names: true), state(run))
      result = simulation.advance(run[:interval])
      interval = IntervalState.create(result.merge(run_id: run[:id]))
      simulation.ledger.each { |row| EnergyLedgerEntry.create(row.merge(interval_id: interval.id)) }
      simulation.tasks.each { |row| TaskState.create(row.merge(interval_id: interval.id)) }
      SimulationRun[run[:id]].update(interval: run[:interval] + 1, version: run[:version] + 1, status: run[:interval] == 23 ? 'finished' : 'running')
      interval.values
    end

    def self.resolve_day(input)
      run = active!(input)
      while run[:interval] < 24
        step(run)
        run = Catalog.find(:simulation_runs, run[:id])
      end
      run
    end
  end
end
