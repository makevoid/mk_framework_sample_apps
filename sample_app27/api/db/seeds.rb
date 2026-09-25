# frozen_string_literal: true

require_relative '../app'
module SampleApp27
  module Seeds
    def self.run
      Catalog.transaction do
        return unless ParticipantAccount.empty? && Round.empty?

        facilitator, members = accounts
        round = Round.create(name: 'A little more neighborhood', description: 'Five fictional ideas for a more generous everyday life in the Willow Quarter.',
                             budget_cents: 10_000_000)
        projects = projects(round.id)
        Voting.open({ id: round.id, version: 1, tie_order: [projects[1].id, projects[0].id, projects[2].id, projects[3].id, projects[4].id].to_json }, facilitator)
        ballots(round.id, projects, members)
        Round.create(name: 'The next conversation', description: 'A draft round for exploring another neighborhood budget.', budget_cents: 5_000_000)
      end
    end

    def self.accounts
      facilitator = ParticipantAccount.create(name: 'Robin / facilitator', email: 'facilitator@commonground.test', role: 'facilitator',
                                              password_hash: Auth.hash_password('commons275208')).values
      password = Auth.hash_password('neighbor275208')
      members = [['Alex / your demo account', 'neighbor'], ['Tara', 'tara'], ['Owen', 'owen'], ['Jules', 'jules'], ['Noor', 'noor']].map do |name, email|
        ParticipantAccount.create(name: name, email: "#{email}@commonground.test", password_hash: password).values
      end
      [facilitator, members]
    end

    def self.project_specs
      [
        ['A pocket garden for everyone', 'pocket-garden', 'Greener streets', 6_000_000,
         'Turn a quiet corner into a shared garden with accessible paths, seats and generous planting.'],
        ['A room full of stories', 'reading-room', 'Learning together', 7_000_000,
         'Fit out a small neighborhood reading room with warm shelving, flexible seating and space for conversation.'],
        ['Keep the wheels turning', 'cycle-workshop', 'Everyday mobility', 3_000_000,
         'Create a covered community cycle-repair station with tools, work stands and a welcoming demonstration bench.'],
        ['A street made for play', 'play-street', 'Growing up here', 2_000_000,
         'Add removable play elements, a painted gathering area and shaded seating to a fictional local street.'],
        ['Let the rain stay a while', 'rain-garden', 'Water and wildlife', 4_000_000,
         'Replace hard paving with a planted rain garden and a small boardwalk for watching seasonal change.']
      ]
    end

    def self.projects(round_id)
      project_specs.map do |title, asset, category, cents, description|
        project = ProjectProposal.create(round_id: round_id, title: title, asset_key: asset, category: category, description: description)
        CostRevision.create(project_id: project.id, amount_cents: cents, notes: 'Fictional all-in estimate in integer euro cents; no transfer is made.')
        EligibilityDecision.create(project_id: project.id, decision: 'eligible', reason: 'Within the fictional round scope and ready for comparison.')
        project
      end
    end

    def self.ballots(round_id, projects, members)
      [[0, 1, 2], [0, 1, 2, 3], [0, 1, 2, 3, 4], [0, 1]].each_with_index do |indexes, index|
        participant = members[index + 1]
        Voting.save_draft({ id: round_id, version: 0, choices: indexes.map { |i| projects[i].id }.to_json }, participant)
        Voting.submit({ id: round_id, version: 1 }, participant)
      end
    end
  end
end
