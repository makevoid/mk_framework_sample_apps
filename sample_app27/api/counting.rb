# frozen_string_literal: true

require 'digest'
module SampleApp27
  module Counting
    def self.closed_round(input)
      round = Catalog.find(:rounds, input[:id])
      Catalog.version!(round, input)
      raise MK::Conflict, 'Close voting before counting or correcting a result.' unless ['closed', 'published'].include?(round[:status])

      round
    end

    def self.inputs(round_id)
      ballots = DB[:submitted_ballots].where(round_id: round_id).order(:id).all
      ballot_ids = ballots.map { |ballot| ballot[:id] }
      { rules: JSON.parse(DB[:rule_snapshots][round_id: round_id][:manifest]), ballots: ballots,
        choices: DB[:ballot_choices].where(ballot_id: ballot_ids).order(:id).all,
        decisions: DB[:ballot_decisions].where(ballot_id: ballot_ids).order(:id).all }
    end

    def self.fingerprint(data) = Digest::SHA256.hexdigest(JSON.generate(Output.json(data)))

    def self.included_ids(data)
      data[:ballots].filter_map do |ballot|
        decision = data[:decisions].reverse.find { |item| item[:ballot_id] == ballot[:id] }
        ballot[:id] unless decision && decision[:decision] == 'excluded'
      end
    end

    def self.ranking(data)
      included = included_ids(data)
      choices = data[:choices].select { |choice| included.include?(choice[:ballot_id]) }
      approvals = choices.group_by { |choice| choice[:project_id] }.transform_values(&:length)
      order = data[:rules]['tie_order']
      projects = data[:rules]['projects'].map do |entry|
        { project_id: entry['project']['id'], cost_cents: entry['cost']['amount_cents'], approvals: approvals.fetch(entry['project']['id'], 0) }
      end
      projects.sort_by { |entry| [-entry[:approvals], order.index(entry[:project_id])] }
    end

    def self.allocate(data)
      remaining = data[:rules]['budget_cents']
      ranking(data).map.with_index do |entry, index|
        before = remaining
        funded = entry[:cost_cents] <= remaining
        remaining -= entry[:cost_cents] if funded
        entry.merge(rank: index + 1, before_cents: before, after_cents: remaining, funded: funded,
                    reason: funded ? 'Fits the remaining budget.' : 'Skipped: cost exceeds the remaining budget; continue to the next project.')
      end
    end

    def self.run(input)
      round = closed_round(input)
      data = inputs(round[:id])
      allocation = allocate(data)
      count = CountRun.create(round_id: round[:id], fingerprint: fingerprint(data), inputs: JSON.generate(Output.json(data)), remaining_cents: allocation.last[:after_cents])
      allocation.each { |entry| AllocationEntry.create(entry.merge(count_id: count.id)) }
      Round[round[:id]].update(version: round[:version] + 1)
      count.values
    end

    def self.publish(input)
      round = closed_round(input)
      count = Catalog.find(:count_runs, input[:count_id])
      raise MK::BadRequest, 'The count belongs to another round.' unless count[:round_id] == round[:id]

      data = inputs(round[:id])
      raise MK::Conflict, 'Ballot counting status changed. Recount before publishing.' unless count[:fingerprint] == fingerprint(data)

      seal(input, round, count, data)
    end

    def self.publication_manifest(count, data)
      { rules: data[:rules], allocations: DB[:allocation_entries].where(count_id: count[:id]).order(:rank).all,
        ballot_count: data[:ballots].length, included_count: included_ids(data).length,
        fingerprint: count[:fingerprint], remaining_cents: count[:remaining_cents] }
    end

    def self.seal(input, round, count, data)
      previous = DB[:result_snapshots].where(round_id: round[:id]).order(:id).last
      manifest = publication_manifest(count, data)
      snapshot = ResultSnapshot.create(input.slice(:title, :reason).merge(round_id: round[:id], count_id: count[:id], supersedes_id: previous&.fetch(:id),
                                                                          manifest: JSON.generate(Output.json(manifest)))).values
      Round[round[:id]].update(status: 'published', version: round[:version] + 1)
      snapshot
    end
  end
end
