# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Planning operations for kitchen.
  module Kitchen
    def self.week(request)
      input = request.input.permit(week: String)
      day = date(input.fetch(:week, Date.today.to_s))
      day - ((day.wday + 6) % 7)
    end

    def self.plan(request)
      user = Auth.require_user!(request)
      first = week(request)
      rows = DB[:planned_meals].where(user_id: user[:id], date: first..(first + 6)).order(:date, :meal).all.map { |x| x.merge(recipe: serialize(recipe_row(x[:recipe_id]))) }
      { week: first.to_s, planned_meals: rows }
    end

    def self.plan_meal(request, update: false)
      user = Auth.require_user!(request)
      input = request.input.permit(recipe_id: Integer, date: String, meal: String, servings: Integer)
      day = date(input.fetch(:date, ''))
      raise MK::ValidationError, 'Choose breakfast, lunch or dinner and 1–100 servings' unless MEALS.include?(input[:meal]) && (1..100).cover?(input[:servings].to_i)

      row = DB.transaction(mode: :immediate) do
        recipe_row(input[:recipe_id])
        values = input.to_h.slice(:recipe_id, :meal, :servings).merge(date: day, user_id: user[:id])
        store_planned_meal(request, values, update: update)
      end
      { planned_meal: row }
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'That meal slot is already planned. Edit or remove it first.'
    end

    def self.store_planned_meal(request, values, update:)
      unless update
        key = DB[:planned_meals].insert(values)
        return DB[:planned_meals][id: key]
      end

      dataset = DB[:planned_meals].where(user_id: values[:user_id], id: id(request))
      raise MK::NotFound unless dataset.any?

      dataset.update(values)
      dataset.first
    end

    def self.unplan(request)
      user = Auth.require_user!(request)
      ds = DB[:planned_meals].where(user_id: user[:id], id: id(request))
      row = ds.first or raise MK::NotFound
      ds.delete
      { planned_meal: row }
    end
  end
end
