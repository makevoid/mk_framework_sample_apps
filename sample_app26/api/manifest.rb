# frozen_string_literal: true

module SampleApp26
  module Manifest
    def self.scoring!(values)
      low, high = values.values_at(:score_min, :score_max)
      valid = [low, high].all? { |n| n.is_a?(Integer) && n.between?(-10_000, 10_000) } && low <= high
      raise MK::BadRequest, 'Score bounds must be ordered integers between -10000 and 10000.' unless valid
    end

    def self.component!(values)
      Catalog.find(:component_definitions, values[:definition_id])
      raise MK::BadRequest, 'Choose a registered local card preview.' unless Catalog::ART.include?(values.fetch(:asset_key, 'mosskeeper'))
    end

    def self.valid_count?(entry, key)
      entry.is_a?(Hash) && entry.keys.sort == [key, 'quantity'].sort &&
        entry[key].is_a?(Integer) && entry['quantity'].is_a?(Integer) && entry['quantity'].between?(1, 200)
    end

    def self.counts(text, key)
      entries = Catalog.array(text)
      valid = !entries.empty? && entries.all? { |entry| valid_count?(entry, key) }
      valid &&= entries.map { |entry| entry[key] }.uniq.length == entries.length
      raise MK::BadRequest, 'Use distinct component IDs and whole quantities from 1 to 200.' unless valid

      entries
    end

    def self.scenario!(values)
      raise MK::BadRequest, 'A scenario needs 2 to 6 seats.' unless values[:seat_count]&.between?(2, 6)

      counts(values[:requirements], 'definition_id').each do |entry|
        definition = Catalog.find(:component_definitions, entry['definition_id'])
        raise MK::BadRequest, 'Scenario components must belong to this game.' unless definition[:game_id] == values[:game_id]
      end
    end

    def self.freeze(input)
      rules = Catalog.find(:ruleset_revisions, input[:ruleset_revision_id])
      raise MK::BadRequest, 'Rules must belong to the selected game.' unless rules[:game_id] == input[:game_id]

      components = counts(input[:components], 'revision_id').map { |entry| component_snapshot(entry, input[:game_id]) }
      ids = components.map { |entry| entry[:definition][:id] }
      raise MK::BadRequest, 'A prototype can include only one revision of each component definition.' unless ids.uniq == ids

      data = { rules: rules, components: components }
      PrototypeManifest.create(input.slice(:game_id, :ruleset_revision_id, :title).merge(manifest: JSON.generate(Output.json(data)))).values
    end

    def self.component_snapshot(entry, game_id)
      revision = Catalog.find(:component_revisions, entry['revision_id'])
      definition = Catalog.find(:component_definitions, revision[:definition_id])
      raise MK::BadRequest, 'Prototype components must belong to the selected game.' unless definition[:game_id] == game_id

      { definition: definition, revision: revision, quantity: entry['quantity'] }
    end

    def self.setup(prototype, scenario)
      raise MK::BadRequest, 'Choose a scenario from the same game.' unless prototype[:game_id] == scenario[:game_id]

      manifest = JSON.parse(prototype[:manifest])
      available = manifest['components'].to_h { |entry| [entry['definition']['id'], entry['quantity']] }
      JSON.parse(scenario[:requirements]).each do |entry|
        next if available.fetch(entry['definition_id'], 0) >= entry['quantity']

        raise MK::Conflict, "Setup needs #{entry['quantity']} of component ##{entry['definition_id']}; this prototype has #{available.fetch(entry['definition_id'], 0)}."
      end
      { scenario: scenario, questions: DB[:test_questions].where(game_id: prototype[:game_id]).order(:id).all }
    end

    def self.deletable!(table, id)
      deletable_question!(id) if table == :test_questions
      return unless table == :component_definitions

      used = DB[:scenarios].all.any? { |scenario| JSON.parse(scenario[:requirements]).any? { |entry| entry['definition_id'] == id } }
      raise MK::Conflict, 'This component is required by a test scenario.' if used
    end

    def self.deletable_question!(id)
      referenced = DB[:sessions].all.any? { |session| JSON.parse(session[:setup])['questions'].any? { |q| q['id'] == id } }
      raise MK::Conflict, 'This question belongs to a frozen session setup. Its history must remain available.' if referenced
    end

    def self.score!(session, value)
      prototype = Catalog.find(:prototype_manifests, session[:prototype_id])
      rules = JSON.parse(prototype[:manifest])['rules']
      valid = value.is_a?(Integer) && value.between?(rules['score_min'], rules['score_max'])
      raise MK::BadRequest, "Score must be an integer from #{rules['score_min']} to #{rules['score_max']} under this prototype's frozen rules." unless valid
    end
  end
end
