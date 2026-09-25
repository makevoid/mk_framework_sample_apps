# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp11
  # Companies operations for board.
  module Board
    def self.safe_url?(value)
      return true if value.empty?

      uri = begin
        URI.parse(value)
      rescue StandardError
        nil
      end
      uri && %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo && value.length <= 2000
    end

    def self.save_company(request)
      user = Auth.require_user!(request, 'employer', 'admin')
      company = company_scope(user)[id: request.path_params[:id]] or raise MK::NotFound
      input = request.input.permit(name: String, description: String, location: String, website: String, logo: String, size: String)
      validate_company_profile!(company.merge(input))

      DB[:companies].where(id: company[:id]).update(input)
      { company: DB[:companies][id: company[:id]] }
    end

    def self.validate_company_profile!(updated)
      unless (1..120).cover?(updated[:name].strip.length) && updated[:description].length <= 10_000 && updated[:location].length <= 120 && updated[:size].length <= 80
        raise MK::ValidationError,
              'Check the company name and profile lengths'
      end
      raise MK::ValidationError, 'Website must be HTTP or HTTPS' unless safe_url?(updated[:website])
      raise MK::ValidationError, 'Use a local logo' unless %r{\A(?:[a-z0-9-]+|/uploads/[a-f0-9]{32})\z}.match?(updated[:logo])
    end
  end
end
