# frozen_string_literal: true

require_relative '../app'
module SampleApp26
  module Seeds
    def self.run
      Catalog.transaction do
        return unless Game.empty?

        game = Game.create(name: 'Afterglow', description: 'A fictional woodland card game about keeping a small forest alight. Test the choices, not the players.')
        components = components(game.id)
        rules = rules(game.id)
        prototypes = prototypes(game.id, rules, components)
        scenario = scenario(game.id, components)
        question = TestQuestion.create(game_id: game.id, prompt: 'When did a choice feel obvious rather than interesting?', required: true)
        TestQuestion.create(game_id: game.id, prompt: 'Which card invited the best conversation?', required: false)
        sessions(prototypes, scenario, question)
      end
    end

    def self.components(game_id)
      [['Mosskeeper', 'mosskeeper'], ['Lantern fox', 'lantern-fox'], ['Moon moth', 'moon-moth'], ['River spirit', 'river-spirit']].map do |name, asset|
        definition = ComponentDefinition.create(game_id: game_id, name: name, kind: 'character card')
        ComponentRevision.create(definition_id: definition.id, title: "#{name} / first proof", asset_key: asset,
                                 text: 'Keep one light, then offer a card to your neighbour. The printed preview is illustrative; these are the recorded test rules.')
      end
    end

    def self.rules(game_id)
      [RulesetRevision.create(game_id: game_id, title: '01 / Shared light', scoring_label: 'Lantern points', score_min: 0, score_max: 50,
                              text: 'Take turns keeping a light or sharing a card. After six rounds, manually score one point per light and two per matched pair.'),
       RulesetRevision.create(game_id: game_id, title: '02 / A brighter exchange', scoring_label: 'Glow points', score_min: 0, score_max: 100,
                              text: 'Take turns keeping a light or sharing a card. After six rounds, manually score two points per light and five per matched pair.')]
    end

    def self.prototypes(game_id, rules, components)
      rules.map.with_index do |rule, index|
        Manifest.freeze(game_id: game_id, ruleset_revision_id: rule.id, title: "Afterglow / P0#{index + 1}",
                        components: JSON.generate(components.map { |c| { revision_id: c.id, quantity: 6 } }))
      end
    end

    def self.scenario(game_id, components)
      Scenario.create(game_id: game_id, title: 'Two by the campfire', description: 'Two players. Six of each character card in the shared supply. Play six rounds.',
                      seat_count: 2, requirements: JSON.generate(components.map { |c| { definition_id: c.definition_id, quantity: 6 } }))
    end

    def self.sessions(prototypes, scenario, question)
      closed_session(prototypes[0], scenario, question, 'First light', { 'Noor' => 14, 'Eli' => 11 })
      closed_session(prototypes[0], scenario, question, 'The sharing question', { 'Ada' => 17, 'Jules' => 13 })
      closed_session(prototypes[1], scenario, question, 'A brighter exchange', { 'Noor' => 32, 'Jules' => 27 })
      SessionFlow.start_session(prototype_id: prototypes[1][:id], scenario_id: scenario.id, scenario_version: scenario.version,
                                title: 'Tonight at the table', names: JSON.generate(['Mika', 'Rae']))
    end

    def self.closed_session(prototype, scenario, question, title, results)
      session = SessionFlow.start_session(prototype_id: prototype[:id], scenario_id: scenario.id, scenario_version: scenario.version,
                                          title: title, names: JSON.generate(results.keys))
      seats = Seat.where(session_id: session[:id]).order(:position).all
      SessionFlow.turn(id: session[:id], version: 1, seat_id: seats[0].id, move: 'Shared a lantern fox', notes: 'The exchange opened a useful decision for the other player.')
      seats.each_with_index { |seat, i| SessionFlow.score(id: session[:id], version: 2 + i, seat_id: seat.id, score: results.values[i], notes: 'Manual final score.') }
      SessionFlow.observe(id: session[:id], version: 4, question_id: question.id,
                          text: 'Keeping a final light felt automatic; the middle rounds offered more interesting exchanges.')
      SessionFlow.close(id: session[:id], version: 5)
    end
  end
end
