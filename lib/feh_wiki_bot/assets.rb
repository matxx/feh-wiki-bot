# frozen_string_literal: true

require 'json'

module FehWikiBot
  # Reads the game data from a clone of feh-assets-json (used as is, never updated).
  class Assets
    SIBLING_CLONE = File.expand_path('../../../feh-assets-json', __dir__)

    # Person skills: 5 rarities x 15 slots, the slots 0-6 are the skills equipped when summoned
    DEFAULT_SLOTS = (0..6)

    # name: English name, default: lowest rarity where it is equipped (or nil), unlock: lowest rarity where it is known
    Skill = Data.define(:name, :default, :unlock)

    attr_reader :path

    def self.default_path
      path = ENV.fetch('FEH_ASSETS_JSON_PATH', '')
      path.empty? ? SIBLING_CLONE : path
    end

    def initialize(path = self.class.default_path)
      @path = path
    end

    # by TagID (ex: "PID_アルフォンス") or else by IntID: the TagID of the wiki can differ from the game
    # (ex: "PID_シャロン22025味方" for "PID_シャロン2味方"), nil for an unknown unit
    def person(tag, int_id = nil)
      persons[tag] || (int_id && persons_by_int_id[int_id.to_i])
    end

    # [Skill]
    def skills_of(person)
      rarities = Hash.new { |h, k| h[k] = { default: [], unlock: [] } }
      person['skills'].each.with_index(1) do |tags, rarity|
        tags.each_with_index do |tag, slot|
          next if tag.nil?

          rarities[tag][:unlock] << rarity
          rarities[tag][:default] << rarity if DEFAULT_SLOTS.cover?(slot)
        end
      end

      rarities.map { |tag, r| Skill.new(name: skill_name(tag), default: r[:default].min, unlock: r[:unlock].min) }
    end

    private

    def skill_name(tag)
      messages[skills.fetch(tag)['name_id']] || raise("no English name for the skill #{tag}")
    end

    def persons = @persons ||= load_list('Common/SRPG/Person').to_h { |x| [x['id_tag'], x] }
    def persons_by_int_id = @persons_by_int_id ||= persons.values.to_h { |x| [x['id_num'], x] }
    def skills = @skills ||= load_list('Common/SRPG/Skill').to_h { |x| [x['id_tag'], x] }
    def messages = @messages ||= load_list('USEN/Message/Data').to_h { |x| [x['key'], x['value']] }

    def load_list(dir)
      files = Dir[File.join(path, 'files/assets', dir, '*.json')]
      raise "no file found in #{dir} (feh-assets-json: #{path})" if files.empty?

      files.sort.flat_map { |file| JSON.parse(File.read(file)) }
    end
  end
end
