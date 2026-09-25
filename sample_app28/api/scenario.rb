# frozen_string_literal: true

require 'digest'
module SampleApp28
  module Scenario
    ALGORITHM = 'biome-integer-season-sha256-v1'
    FACTORS = { 'meadow' => 100, 'woodland' => 80, 'wetland' => 60, 'stone' => 20 }.freeze

    def self.fingerprint(data) = Digest::SHA256.hexdigest(JSON.generate(Output.json(data)))

    def self.order(species, feeding, complete: true)
      consumers = species_ids(species, 'consumer')
      mapping = feeding.to_h { |f| [f[:consumer_id], f[:prey_id]] }
      raise MK::Conflict, 'Every consumer needs exactly one food rule.' if complete && (consumers - mapping.keys).any?

      producers = species_ids(species, 'producer')
      topological(mapping, producers)
    end

    def self.species_ids(species, kind) = species.select { |s| s[:kind] == kind }.map { |s| s[:id] }

    def self.topological(mapping, done)
      pending = mapping.keys
      until pending.empty?
        ready = pending.select { |id| ready?(id, mapping, done) }.sort
        raise MK::Conflict, 'Food-chain cycles are not allowed.' if ready.empty?

        done.concat(ready)
        pending -= ready
      end
      done
    end

    def self.ready?(id, mapping, done) = done.include?(mapping[id]) || !mapping.key?(mapping[id])

    def self.capacity(cell, species, rules)
      return 0 unless JSON.parse(species['habitats']).include?(cell['habitat'])

      rules['capacity'] * FACTORS.fetch(cell['habitat']) / 100
    end

    def self.freeze(input)
      world = Catalog.find(:worlds, input[:world_id])
      Catalog.version!(world, input)
      rules = Catalog.find(:rule_revisions, input[:rule_revision_id])
      raise MK::BadRequest, 'Rules belong to another world.' unless rules[:world_id] == world[:id]

      manifest = manifest(world, rules)
      validate_initial!(manifest)
      ScenarioSnapshot.create(input.slice(:world_id, :rule_revision_id, :title).merge(manifest: JSON.generate(manifest), fingerprint: fingerprint(manifest))).values
    end

    def self.manifest(world, rules)
      species = DB[:species].where(world_id: world[:id]).order(:id).all
      raise MK::Conflict, 'A scenario needs at least one producer.' unless species.any? { |s| s[:kind] == 'producer' }

      feeding = DB[:feeding_rules].where(world_id: world[:id]).order(:id).all
      cells = DB[:habitat_cells].where(world_id: world[:id]).order(:id).all
      JSON.parse(JSON.generate(Output.json({ world: world, species: species, cells: cells, feeding: feeding, rules: rules,
                                             order: order(species, feeding), algorithm: ALGORITHM })))
    end

    def self.validate_initial!(manifest)
      manifest['cells'].each do |cell|
        initial = Catalog.populations!(cell['populations'], manifest['world']['id'])
        manifest['species'].each do |species|
          count = initial.fetch(species['id'].to_s, 0)
          next if count <= capacity(cell, species, manifest['rules'])

          raise MK::Conflict, "#{species['name']} exceeds suitable habitat capacity at cell #{cell['x'] + 1},#{cell['y'] + 1}."
        end
      end
    end

    def self.initial(manifest)
      manifest['cells'].to_h do |cell|
        initial = JSON.parse(cell['populations'])
        [cell['id'].to_s, manifest['species'].to_h { |s| [s['id'].to_s, initial.fetch(s['id'].to_s, 0)] }]
      end
    end
  end
end
