# frozen_string_literal: true

module SampleApp21
  module Catalog
    def self.index(request, model, resource)
      page = request.page
      query = search(model, request.params['q'].to_s.strip[0, 100])
      status = request.params['status'].to_s
      query = query.where(status: status) if model.columns.include?(:status) && !status.empty?
      { records: query.order(:id).limit(page[:limit], page[:offset]).all.map(&:values), total: query.count }
    end

    def self.search(model, text)
      return model.dataset if text.empty?

      columns = model.db_schema.select { |_key, settings| settings[:type] == :string }.keys
      pattern = "%#{model.dataset.escape_like(text)}%"
      terms = columns.map { |column| Sequel.ilike(column, pattern) }
      terms << Sequel.expr(id: text.to_i) if /\A\d+\z/.match?(text)
      terms.empty? ? model.where(Sequel.lit('1 = 0')) : model.where(Sequel.|(*terms))
    end

    def self.show(request, model, resource)
      record = model[request.path_params[:id]] or raise MK::NotFound
      { record: record.values }
    end

    def self.attributes(request, resource)
      values = request.input.permit(**SCHEMAS.fetch(resource))
      values.each do |key, value|
        raise MK::BadRequest, "#{key} is too long" if value.is_a?(String) && value.length > 5000

        values[key] = date(value) if key.to_s.end_with?('_on')
      end
      values
    end

    def self.date(value)
      raise MK::BadRequest, 'Use a real YYYY-MM-DD date' unless /\A\d{4}-\d{2}-\d{2}\z/.match?(value.to_s)

      Date.iso8601(value)
    rescue Date::Error
      raise MK::BadRequest, 'Use a real YYYY-MM-DD date'
    end

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ForeignKeyConstraintViolation
      raise MK::Conflict, 'Related records are missing or this record has protected history'
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'That unique value is already in use'
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This change conflicts with stored records'
    end

    def self.create(request, model, resource)
      transaction do
        record = model.new(attributes(request, resource))
        Workflow.guard(resource, record.values, nil)
        record.save.values
      end
    end

    def self.update(request, model, resource)
      values = attributes(request, resource)
      version = request.input.permit(version: Integer).fetch(:version) { raise MK::BadRequest, 'version is required' }
      transaction do
        record = model[request.path_params[:id]] or raise MK::NotFound
        raise MK::Conflict, 'This record changed. Reload before editing.' unless record.version == version

        Workflow.guard(resource, record.values.merge(values), record)
        record.set(values.merge(version: version + 1)).save.values
      end
    end

    def self.delete(request, model, resource)
      transaction do
        record = model[request.path_params[:id]] or raise MK::NotFound
        Workflow.guard(resource, record.values, record, deleting: true)
        record.destroy
        { deleted: true }
      end
    end

    def self.options
      { catalogs: MODELS.transform_values { |model| model.order(:id).limit(1000).all.map(&:values) },
        totals: MODELS.transform_values(&:count), limit: 1000 }
    end
  end
end

require_relative 'catalog/schema'
