# frozen_string_literal: true

require_relative '../app'
module SampleApp18
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    REQUESTS = [
      ['A calmer workspace, after dark', 'A true dark mode would make late-night work easier on the eyes. Let it follow the system theme, with an option to keep it on.',
       'experience', 'planned', 28],
      ['Connect the tools we already love', 'Bring calendar context into the workspace so our team can plan without switching tabs.', 'integrations', 'under_review', 21],
      ['Make every action keyboard friendly',
       'Let us navigate, select, and move between sections without reaching for the mouse. Visible focus states make a big difference.', 'accessibility', 'shipped', 19],
      ['Find that one thing, instantly', 'Search across projects and archived work with a single shortcut, and keep recent searches close at hand.', 'performance',
       'in_progress', 17],
      ['A weekly digest worth opening', 'Give us a quiet summary inside the app: what moved forward, what needs attention, and what is coming next.', 'experience',
       'under_review', 12],
      ['Export reports with the full picture', 'Keep dates, tags, and comments together in an accessible export that works outside the workspace.', 'integrations',
       'shipped', 10],
      ['A home for reusable project templates', 'Save a project structure once and reuse it when the next similar piece of work comes along.', 'experience', 'planned', 8],
      ['Less waiting on large boards', 'Keep navigation responsive even when a team has several hundred items in a single project.', 'performance', 'in_progress', 6]
    ].freeze

    def self.run
      DB.transaction do
        seed_users
        seed_requests
      end
    end

    def self.seed_users
      unless DB[:users][email: 'member@signalboard.test']
        DB[:users].insert(name: 'Maya Chen', email: 'member@signalboard.test', password_hash: Auth.hash_password('member186990'), role: 'member',
                          created_at: Time.now.utc)
      end
      return if DB[:users][email: 'admin@signalboard.test']

      DB[:users].insert(name: 'Alex Morgan', email: 'admin@signalboard.test', password_hash: Auth.hash_password('admin186990'), role: 'admin', created_at: Time.now.utc)
    end

    def self.seed_requests
      return unless DB[:requests].empty?

      owner = DB[:users][email: 'member@signalboard.test'][:id]
      maintainer = DB[:users][email: 'admin@signalboard.test'][:id]
      release = DB[:releases].insert(title: 'A little less friction.',
                                     body: "Our September update makes the everyday things feel better. Keyboard navigation now reaches every corner of " \
                                       "the workspace, and exported reports keep the details you need.\n\nBuilt from your feedback. Thank you for " \
                                       "helping shape what comes next.", date: Date.today - 3, published: true)
      items = REQUESTS
      voters = 28.times.map do |i|
        DB[:users].insert(name: "Community member #{i + 1}", email: "demo#{i}@signalboard.test", password_hash: Auth.hash_password(SecureRandom.hex(20)), role: 'member',
                          created_at: Time.now.utc)
      end
      items.each_with_index { |record, i| seed_request(record, i, { owner: owner, maintainer: maintainer, release: release, voters: voters }) }
    end

    def self.seed_request(record, index, context)
      owner, maintainer, release, voters = context.values_at(:owner, :maintainer, :release, :voters)
      title, desc, tag, status, votes = record
      key = DB[:requests].insert(user_id: owner, title: title, description: desc, tag: tag, status: status, release_id: status == 'shipped' ? release : nil,
                                 created_at: Time.now.utc - (index + 1) * 86_400)
      voters.first(votes).each { |uid| DB[:votes].insert(request_id: key, user_id: uid) }
      DB[:history].insert(request_id: key, user_id: maintainer, from_status: 'pending', to_status: status, note: 'Reviewed by the product team',
                          created_at: Time.now.utc - index * 86_400)
      DB[:comments].insert(request_id: key, user_id: maintainer,
                           body: seed_comment(index),
                           created_at: Time.now.utc)
    end

    def self.seed_comment(index)
      return 'We are exploring a system-aware theme. Which screens do you use most after dark?' if index.zero?

      'Thanks for the thoughtful feedback. We will keep progress visible here.'
    end
  end
end
