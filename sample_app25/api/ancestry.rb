# frozen_string_literal: true

module SampleApp25
  module Ancestry
    def self.graph(tree_id, extra: nil, redirect: nil)
      roots = identity_roots(tree_id, redirect)
      edges = DB[:relationship_claims].where(tree_id: tree_id, status: 'accepted').order(:id).all + [extra].compact
      pairs = edges.map { |edge| [roots.fetch(edge[:parent_id]), roots.fetch(edge[:child_id])] }.uniq
      levels = order(roots.values.uniq, pairs)
      { nodes: nodes(roots, levels),
        edges: edges.map { |edge| edge.merge(parent: roots.fetch(edge[:parent_id]), child: roots.fetch(edge[:child_id])) } }
    end

    def self.identity_roots(tree_id, redirect)
      DB[:people].where(tree_id: tree_id).order(:id).all.to_h do |person|
        [person[:id], Identity.resolve(person[:id], redirect: redirect)]
      end
    end

    def self.nodes(roots, levels)
      roots.values.uniq.map do |id|
        { id: id, level: levels[id], members: roots.select { |_key, value| value == id }.keys }
      end
    end

    def self.advance(id, pairs, incoming, levels, queue)
      pairs.filter_map { |parent, child| child if parent == id }.each do |child|
        levels[child] = [levels[child], levels[id] + 1].max
        incoming[child] -= 1
        queue << child if incoming[child].zero?
      end
    end

    def self.order(ids, pairs)
      incoming = ids.to_h { |id| [id, pairs.count { |edge| edge[1] == id }] }
      queue = incoming.select { |_id, count| count.zero? }.keys.sort
      levels = ids.to_h { |id| [id, 0] }
      visited = []
      until queue.empty?
        id = queue.shift
        visited << id
        advance(id, pairs, incoming, levels, queue)
      end
      raise MK::Conflict, 'This would create an ancestry cycle. Keep the claim unresolved or reject it.' unless visited.length == ids.length

      levels
    end

    def self.difference(child, parent)
      child - parent if child && parent
    end

    def self.date_reasoning(claim)
      parent = Catalog.find(:people, claim[:parent_id])
      child = Catalog.find(:people, claim[:child_id])
      low = difference(child[:birth_earliest], parent[:birth_latest])
      high = difference(child[:birth_latest], parent[:birth_earliest])
      { minimum_age: low, maximum_age: high, uncertain: low.nil? || high.nil? || low != high,
        contradictory: high&.negative? }
    end
  end
end
