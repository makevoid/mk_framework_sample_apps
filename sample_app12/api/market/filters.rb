# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Filters operations for market.
  module Market
    def self.filter(scope, input)
      [:category, :brand, :condition, :town].each { |key| scope = scope.where(key => input[key]) unless input.fetch(key, '').empty? }
      scope = search_filter(scope, input[:q])
      [:min_price, :max_price].each { |key| scope = price_filter(scope, input[key], key) }
      validate_price_range!(input)
      scope
    end

    def self.search_filter(scope, query)
      return scope if query.to_s.empty?

      query = text!(query, 1, 120, 'Search')
      pattern = "%#{scope.escape_like(query)}%"
      scope.where(Sequel.ilike(:title, pattern) | Sequel.ilike(:description, pattern))
    end

    def self.price_filter(scope, input, key)
      return scope if input.nil? || input == ''
      raise MK::BadRequest, 'Price must be a nonnegative whole number of cents' unless /\A\d{1,9}\z/.match?(input.to_s)

      value = input.to_i
      key == :min_price ? scope.where { price_cents >= value } : scope.where { price_cents <= value }
    end

    def self.validate_price_range!(input)
      return if input[:min_price].to_s == '' || input[:max_price].to_s == '' || input[:min_price].to_i <= input[:max_price].to_i

      raise MK::BadRequest, 'Minimum price exceeds maximum'
    end
  end
end
