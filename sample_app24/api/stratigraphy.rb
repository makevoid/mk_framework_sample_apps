# frozen_string_literal: true

module SampleApp24
  module Stratigraphy
    # Group equivalent contexts before ordering. A relationship inside a group
    # is a cycle, including relationships introduced by transitive equivalence.
    def self.representatives(contexts, equivalents)
      parents = contexts.to_h { |context| [context[:id], context[:id]] }
      root = lambda do |id|
        id = parents.fetch(id) until parents.fetch(id) == id
        id
      end
      equivalents.each { |edge| parents[root.call(edge[:right_id])] = root.call(edge[:left_id]) }
      contexts.to_h { |context| [context[:id], root.call(context[:id])] }
    end

    def self.analyze(contexts, links, equivalents)
      roots = representatives(contexts, equivalents)
      groups = contexts.group_by { |context| roots.fetch(context[:id]) }
      edges = links.map { |link| [roots.fetch(link[:upper_id]), roots.fetch(link[:lower_id])] }.uniq
      ordered, levels = order(groups.keys, edges)
      { groups: ordered.map { |id| { id: id, level: levels[id], contexts: groups[id].map { |context| context[:id] } } },
        edges: edges.map { |upper, lower| { upper: upper, lower: lower } } }
    end

    def self.order(ids, edges)
      incoming = ids.to_h { |id| [id, edges.count { |edge| edge[1] == id }] }
      queue = incoming.select { |_id, count| count.zero? }.keys.sort
      levels = ids.to_h { |id| [id, 0] }
      ordered = []
      until queue.empty?
        id = queue.shift
        ordered << id
        descend(id, edges, levels, incoming, queue)
      end
      raise MK::Conflict, 'This relationship creates a stratigraphic cycle. Keep the proposal pending or reject it.' unless ordered.length == ids.length

      [ordered, levels]
    end

    def self.descend(id, edges, levels, incoming, queue)
      children = edges.filter_map { |upper, lower| lower if upper == id }
      children.each do |lower|
        levels[lower] = [levels[lower], levels[id] + 1].max
        incoming[lower] -= 1
        queue << lower if incoming[lower].zero?
      end
    end
  end
end
