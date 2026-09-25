# frozen_string_literal: true

module SampleApp4
  class PostsUpdateController < MK::Controller
    route do |r|
      post = Post[r.path_params.fetch(:id)]
      raise MK::NotFound, 'Post not found' unless post

      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass]
      )
      post.set(attributes)
    end
  end
end
