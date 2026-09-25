# frozen_string_literal: true

require_relative '../app'
module SampleApp25
  module Seeds
    def self.run
      Catalog.transaction do
        return unless ResearchTree.empty?

        tree = ResearchTree.create(name: 'The Vale family',
                                   description:
                                     'A fictional family reconstructed from conflicting village records. The archive preserves uncertainty, ' \
                                     'original identities and the reasoning behind each relationship.')
        people = people(tree.id)
        sources = sources(tree.id)
        relationships(tree.id, people, sources)
        events(tree.id, people)
        Identity.propose(tree_id: tree.id, source_id: people[4].id, target_id: people[3].id,
                         reason: 'The same occupation and address appear under Jonas Vale and J. Vail. Compare both originals before merging.')
      end
    end

    def self.people(tree_id)
      people = [
        Person.create(tree_id: tree_id, display_name: 'Elin Vale',
                      biography: 'A weaver named in the river parish register. Her birth year is inferred only within the recorded range.',
                      portrait: 'elin-portrait', birth_earliest: 1820, birth_latest: 1825, death_earliest: 1890, death_latest: 1894),
        Person.create(tree_id: tree_id, display_name: 'Tomas Vale',
                      biography: 'A boatbuilder in the household census. One transcription identifies him as Mira’s father; a later letter disagrees.',
                      portrait: 'tomas-portrait', birth_earliest: 1818, birth_latest: 1822, death_earliest: 1882, death_latest: 1882),
        Person.create(tree_id: tree_id, display_name: 'Mira Vale',
                      biography: 'A daughter listed in two registers. Her exact birth date and paternal relationship remain research questions.',
                      portrait: 'mira-portrait', birth_earliest: 1850, birth_latest: 1854),
        jonas(tree_id),
        duplicate_person(tree_id)
      ]
      name_people(people)
    end

    def self.name_people(people)
      Workflow.add_name(person_id: people[0].id, text: 'Elin Rook', kind: 'earlier surname', notes: 'Spelling transcribed from the fictional parish register.')
      Workflow.add_name(person_id: people[4].id, text: 'J. Vail', kind: 'directory entry', notes: 'Original identifier retained even if identities are later merged.')
      people
    end

    def self.jonas(tree_id)
      Person.create(tree_id: tree_id, display_name: 'Jonas Vale',
                    biography: 'A carpenter mentioned in a family letter. His relationship to Mira may be parental or that of a guardian.',
                    portrait: 'jonas-portrait', birth_earliest: 1827, birth_latest: 1831)
    end

    def self.duplicate_person(tree_id)
      Person.create(tree_id: tree_id, display_name: 'J. Vail',
                    biography: 'A separate identity from a trade directory. Similar initials, occupation and address suggest a possible match with Jonas Vale.',
                    portrait: 'jonas-portrait', birth_earliest: 1828, birth_latest: 1833)
    end

    def self.sources(tree_id)
      register = Source.create(tree_id: tree_id, title: 'River parish register', reference: 'RV / REG / 07', kind: 'register',
                               notes: 'A fictional register with a faint paternal entry. The transcription is a human interpretation.', asset_key: 'archive-table')
      census = Source.create(tree_id: tree_id, title: 'Household census, 1861', reference: 'RV / CEN / 14', kind: 'census',
                             notes: 'A fictional household enumeration. Household roles do not establish biological relationships by themselves.', asset_key: 'river-village')
      letter = Source.create(tree_id: tree_id, title: 'Letter from the riverside', reference: 'RV / LET / 03', kind: 'letter',
                             notes: 'An undated fictional family letter. The word father may refer to a guardian.', asset_key: 'archive-table')
      [Excerpt.create(source_id: register.id, locator: 'Page 7, entry 12', text: 'Mira, daughter of Elin. The following name is difficult to read.'),
       Excerpt.create(source_id: census.id, locator: 'Household 14, line 3', text: 'Tomas Vale, boatbuilder; Elin Vale; Mira, daughter, age recorded as eleven.'),
       Excerpt.create(source_id: letter.id, locator: 'Second leaf, final paragraph', text: 'Mira will return to her father Jonas when the river is passable.')]
    end

    def self.relationships(tree_id, people, excerpts)
      maternal = Workflow.claim(tree_id: tree_id, parent_id: people[0].id, child_id: people[2].id, argument: 'The parish register explicitly names Elin as Mira’s mother.')
      paternal = Workflow.claim(tree_id: tree_id, parent_id: people[1].id, child_id: people[2].id,
                                argument:
                                  'The census places Mira as a daughter in Tomas’s household. The relationship is accepted provisionally, with conflicting evidence retained.')
      alternative = Workflow.claim(tree_id: tree_id, parent_id: people[3].id, child_id: people[2].id,
                                   argument: 'The letter calls Jonas her father. This may contradict the census reading, or indicate a guardian.')
      link_evidence(maternal, paternal, alternative, excerpts)
      review(maternal, 'Explicit relationship, uncertain dates.')
      review(paternal, 'Provisional household interpretation; the conflicting letter needs further research.')
    end

    def self.link_evidence(maternal, paternal, alternative, excerpts)
      Workflow.attach_evidence(claim_id: maternal[:id], excerpt_id: excerpts[0].id, stance: 'supports', notes: 'Explicitly named maternal relationship.')
      Workflow.attach_evidence(claim_id: paternal[:id], excerpt_id: excerpts[1].id, stance: 'supports', notes: 'Household role supports the proposed interpretation.')
      Workflow.attach_evidence(claim_id: paternal[:id], excerpt_id: excerpts[2].id, stance: 'contradicts', notes: 'A different man is called father; keep this visible.')
      Workflow.attach_evidence(claim_id: alternative[:id], excerpt_id: excerpts[2].id, stance: 'supports', notes: 'The letter supplies a competing interpretation.')
    end

    def self.review(claim, notes)
      Workflow.review(id: claim[:id], decision: 'accepted', reviewer: 'Demo researcher', notes: notes,
                      fingerprint: Evidence.fingerprint(Evidence.bundle(claim[:id])))
    end

    def self.events(tree_id, people)
      event = Event.create(tree_id: tree_id, title: 'A household by the river', kind: 'residence', place: 'Fictional River Vale', earliest: 1860, latest: 1862,
                           notes: 'The census and directory place the family in this area. Bounds describe uncertainty, not a continuous stay.')
      Workflow.participate(event_id: event.id, person_id: people[0].id, role: 'resident', notes: 'Named in the census.')
      Workflow.participate(event_id: event.id, person_id: people[2].id, role: 'resident', notes: 'Listed as a daughter in the household.')
    end
  end
end
