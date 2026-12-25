# frozen_string_literal: true

module FehWikiBot
  # Compares all the hero pages with the game.
  class Comparison
    # `changes`: to fix, `ignored`: { change => reason }
    Result = Data.define(:page, :tables, :diff, :changes, :ignored)

    # `results`: units with differences, `skipped`: { page name => reason }
    attr_reader :results, :skipped, :count

    # reads the pages from the wiki (only: page names, all the units if empty)
    def self.fetch(wiki:, only: [], assets: Assets.new, ignored: Ignored.load)
      units = wiki.units
      unknown = only - units.map { |unit| unit['Page'] }
      raise ArgumentError, "unknown units: #{unknown.join(', ')}" if unknown.any?

      units = units.select { |unit| only.include?(unit['Page']) } if only.any?
      pages = wiki.pages(units.map { |unit| unit['Page'] })
      wiki.log 'comparing with the game...'
      new(units:, pages:, assets:, ignored:)
    end

    # units: rows of `Wiki#units`
    def initialize(units:, pages:, assets:, ignored:)
      @results = []
      @skipped = {}
      @count = 0
      units.each do |unit|
        compare(unit, pages[unit['Page']], assets, ignored)
      rescue SkillTables::Unsupported => e
        skipped[unit['Page']] = "unsupported wikitext: #{e.message}"
      end
      results.sort_by! { |result| result.page.title }
    end

    def to_fix = results.select { |result| result.changes.any? }

    private

    def compare(unit, page, assets, ignored)
      person = assets.person(unit['TagID'], unit['IntID'])
      return skipped[unit['Page']] = "#{unit['TagID']} not found in the game" if person.nil?
      return skipped[unit['Page']] = 'page not found' if page.nil?

      @count += 1
      tables = SkillTables.new(page.text)
      diff = UnitDiff.new(tables, assets.skills_of(person))
      return unless diff.any?

      reasons = diff.changes.to_h { |change| [change, ignored.reason(page.title, change)] }
      results << Result.new(
        page:, tables:, diff:, changes: reasons.select { |_, reason| reason.nil? }.keys, ignored: reasons.compact,
      )
    end
  end
end
