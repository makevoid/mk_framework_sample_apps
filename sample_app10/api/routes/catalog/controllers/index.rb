# frozen_string_literal: true

module SampleApp10
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      scope = Entry.where(status: 'published')
      { tags: DB[:tags].where(id: DB[:entry_tags].where(entry_id: scope.select(:id)).select(:tag_id)).order(:name).all,
        series: scope.exclude(series: '').distinct.order(:series).select_map(:series), articles: scope.where(kind: 'article').count, projects: scope.where(kind: 'project').count }
    end
  end
end
