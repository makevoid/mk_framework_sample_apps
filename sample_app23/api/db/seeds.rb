# frozen_string_literal: true

require_relative '../app'
module SampleApp23
  module Seeds
    def self.run
      Catalog.transaction do
        return if Catalog::MODELS.values.any? { |model| model.count.positive? }
        comp = Competition.create(name: 'Northside Sunday League', season: '2026 / 27')
        league = Stage.create(competition_id: comp.id, name: 'League phase', kind: 'league')
        Stage.create(competition_id: comp.id, name: 'Final four', kind: 'knockout')
        clubs = [['Northbank FC', 'NTH', '#b7eb58', 'Northbank'], ['Eastfield Athletic', 'EAS', '#edaa77', 'Eastfield'], ['Riverside Rovers', 'RIV', '#70b6f3', 'Riverside'], ['Parkside United', 'PRK', '#d1b0ef', 'Parkside'], ['Old Town Wanderers', 'OLD', '#e77979', 'Old Town'], ['Southgate City', 'STH', '#f2d76d', 'Southgate'], ['Hillcrest Albion', 'HIL', '#8ed3c5', 'Hillcrest'], ['Westbridge Town', 'WES', '#c1c5cf', 'Westbridge']]
        first = ['Alex', 'Jamie', 'Sam', 'Jordan', 'Morgan', 'Riley', 'Casey', 'Taylor']
        clubs.each_with_index do |(name, code, color, home), index|
          team = Team.create(competition_id: comp.id, name: name, code: code, color: color, home: home)
          ['Keeper', 'Defender', 'Midfielder', 'Forward'].each_with_index do |position, p|
            player = Player.create(competition_id: comp.id, name: "#{first[(index + p) % 8]} #{['Ellis', 'Cole', 'Reed', 'Hayes'][p]}", position: position)
            Membership.create(competition_id: comp.id, team_id: team.id, player_id: player.id, shirt_number: [1, 4, 8, 9][p])
          end
        end
        ['Northbank Ground', 'Riverside Park', 'The Recreation', 'Eastfield Oval'].each do |name|
          venue = Venue.create(competition_id: comp.id, name: name, address: 'Northside · fictional community ground')
          AvailabilityWindow.create(competition_id: comp.id, venue_id: venue.id, starts_at: Time.utc(2026, 8, 1), ends_at: Time.utc(2027, 8, 1))
        end
        Operations.generate(id: league.id, version: 0, starts_at: '2026-08-02T14:00:00Z')
        Operations.publish(id: league.id, version: 1)
        Operations.start_stage(id: league.id, version: 2)
        DB[:fixtures].where(stage_id: league.id).order(:id).each_with_index do |fixture, index|
          next if index >= 25
          [fixture[:home_team_id], fixture[:away_team_id]].each do |team_id|
            DB[:memberships].where(team_id: team_id).each { |m| LineupEntry.create(competition_id: comp.id, fixture_id: fixture[:id], membership_id: m[:id]) }
          end
          fixture = Operations.kickoff(id: fixture[:id], version: fixture[:version])
          result = Operations.submit_result(id: fixture[:id], version: fixture[:version], home_score: (index * 7 + 2) % 5, away_score: (index * 3) % 4, submitted_by: 'Match official')
          Operations.confirm_result(id: result[:id], version: result[:version], reviewer: 'League secretary', reason: 'Checked against the signed match card.')
        end
        result = DB[:result_submissions].order(Sequel.desc(:id)).first
        Operations.dispute(id: result[:id], version: result[:version], reason: 'Away captain reports that the second-half equaliser is missing from the match card.')
        Operations.audit(comp.id, 'Demo: fictional clubs and results. All match times displayed in UTC.')
      end
    end
  end
end
