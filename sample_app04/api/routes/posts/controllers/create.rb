# frozen_string_literal: true

module SampleApp4
  class PostsCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass]
      )
      Post.new(attributes)
    end
  end
end
