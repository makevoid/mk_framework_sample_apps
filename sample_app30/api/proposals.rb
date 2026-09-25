# frozen_string_literal: true

module SampleApp30
  module Proposals
    def self.payload(data)
      result = JSON.parse(data[:value].to_s, symbolize_names: true)
      raise MK::BadRequest, 'A proposal value must be an object.' unless result.is_a?(Hash)

      result
    rescue JSON::ParserError
      raise MK::BadRequest, 'A proposal value must be a JSON-object string.'
    end

    def self.validate!(data)
      draft = Catalog.find(:atlas_drafts, data[:draft_id])
      value = payload(data)
      case data[:kind]
      when 'terrain' then terrain!(draft, data, value)
      when 'territory' then territory!(draft, data, value)
      else raise MK::BadRequest, 'Choose a terrain or territory proposal.'
      end
    end

    def self.terrain!(draft, data, value)
      raise MK::BadRequest, 'A terrain proposal needs terrain and a boolean outlet flag.' unless value.keys.sort == [:outlet, :terrain] && [true, false].include?(value[:outlet])

      Eras.terrain_data(draft, value.merge(cell_id: data[:subject_id]))
    end

    def self.territory!(draft, data, value)
      faction = Catalog.find(:factions, data[:subject_id])
      raise MK::BadRequest, 'Choose a faction in this world.' unless faction[:world_id] == draft[:world_id]
      unless value.keys.sort == [:allow_enclaves, :cells] && [true, false].include?(value[:allow_enclaves])
        raise MK::BadRequest, 'A territory proposal needs cells and a boolean enclave flag.'
      end

      Geometry.ids(JSON.generate(value[:cells])).each { |id| Geometry.cell!(id, draft[:world_id]) }
    end

    def self.resolve(input, status)
      proposal = Catalog.find(:change_proposals, input[:id])
      Catalog.version!(proposal, input)
      raise MK::Conflict, 'This proposal is already resolved.' unless proposal[:status] == 'pending'

      draft = Catalog.draft!(proposal[:draft_id])
      Catalog.version!(draft, version: input[:draft_version])
      apply(proposal, draft) if status == 'applied'
      record = ChangeProposal[proposal[:id]].update(status: status, version: proposal[:version] + 1).values
      Catalog.touch(draft[:id])
      record
    end

    def self.apply(proposal, draft)
      validate!(proposal)
      value = payload(proposal)
      cells = if proposal[:kind] == 'terrain'
                TerrainRevision.create(Eras.terrain_data(draft, value.merge(cell_id: proposal[:subject_id])))
                [proposal[:subject_id]]
              else
                apply_territory(proposal, value)
                value[:cells]
              end
      HistoricalEvent.create(draft_id: draft[:id], year: draft[:year], title: proposal[:event_title],
                             description: proposal[:description], cells: JSON.generate(cells))
    end

    def self.apply_territory(proposal, value)
      old = DB[:territory_drafts][draft_id: proposal[:draft_id], faction_id: proposal[:subject_id]]
      data = { draft_id: proposal[:draft_id], faction_id: proposal[:subject_id], cells: JSON.generate(value[:cells]), allow_enclaves: value[:allow_enclaves] }
      Geometry.territory!(data, old)
      if old
        TerritoryDraft[old[:id]].update(data.merge(version: old[:version] + 1))
      else
        TerritoryDraft.create(data)
      end
    end
  end
end
