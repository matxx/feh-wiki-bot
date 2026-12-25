# frozen_string_literal: true

module FehWikiBot
  # Compares the rarities of the skills of a hero page with the ones of the game.
  class UnitDiff
    # field: "Default" or "Unlock", wiki & game: rarities (nil if none)
    Change = Data.define(:key, :skill, :field, :wiki, :game) do
      def slot = key.sub(/\d+\z/, '')
      def to_s = "#{skill} (#{key}#{field}): #{wiki || '-'} -> #{game || '-'}"
    end

    # `changes`: can be fixed, `only_on_wiki` & `only_in_game`: names of skills to check by hand
    attr_reader :changes, :only_on_wiki, :only_in_game

    def initialize(tables, game_skills)
      @changes = []
      @only_on_wiki = []

      skills = game_skills.group_by { |skill| normalize(skill.name) }
      tables.entries.each { |entry| compare(entry, find(skills, entry.name)) }
      @only_in_game = skills.values.flatten.map(&:name)
    end

    def any? = [changes, only_on_wiki, only_in_game].any?(&:any?)

    private

    # The page can use the name of the skill page, ex: "Falchion (Mystery)" for "Falchion".
    # The skill is removed from the list: what remains at the end is missing on the page.
    def find(skills, name)
      [name, name.sub(/ \([^)]*\)\z/, '')].each do |candidate|
        found = skills[normalize(candidate)]
        next if found.nil?

        return found.size == 1 ? skills.delete(normalize(candidate)).first : nil
      end
      nil
    end

    def normalize(name) = name.unicode_normalize(:nfc).tr('’', "'").strip

    def compare(entry, skill)
      return only_on_wiki << entry.name if skill.nil?

      { 'Default' => :default, 'Unlock' => :unlock }.each do |field, attribute|
        wiki = entry.public_send(attribute)
        game = skill.public_send(attribute)
        changes << Change.new(key: entry.key, skill: entry.name, field:, wiki:, game:) if wiki != game
      end
    end
  end
end
