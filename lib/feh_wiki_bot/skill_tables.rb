# frozen_string_literal: true

module FehWikiBot
  # The skill tables of the wikitext of a hero page:
  #
  #   {{Specials Table
  #   |special1=New Moon
  #   |special1Default=4
  #   |special1Unlock=3
  #   }}
  #
  # Only the lines of the changed parameters are modified, the rest of the page is kept byte for byte.
  # A table which is not made of plain "|name=value" parameters is refused (`Unsupported`) rather than guessed.
  class SkillTables
    class Unsupported < StandardError; end

    # one skill of a table, ex: key "special1", slot "special"
    Entry = Data.define(:key, :name, :default, :unlock) do
      def slot = key.sub(/\d+\z/, '')
    end

    TABLE = /\{\{(?:Weapons|Assists|Specials|Passives) Table\s*(?=[|}])(?<body>.*?)\}\}/m
    PARAM = /\|(?<name>[^=|]+)=(?<value>[^|]*)/
    SKILL_KEY = /\A(?:weapon|assist|special|passive[ABCX])\d+\z/
    FIELDS = ['Default', 'Unlock'].freeze

    attr_reader :text

    def initialize(text)
      @text = text.dup.freeze
      @params = parse
    end

    def entries
      @params.filter_map do |name, param|
        next if !SKILL_KEY.match?(name) || param[:value].empty?

        Entry.new(key: name, name: param[:value], default: rarity("#{name}Default"), unlock: rarity("#{name}Unlock"))
      end
    end

    # new wikitext, with a rarity of a skill changed (nil to remove it)
    def with(key, field, rarity)
      raise ArgumentError, "unknown field #{field}" unless FIELDS.include?(field)
      raise ArgumentError, "unknown skill #{key}" unless @params.key?(key)

      param = @params["#{key}#{field}"]
      return insert(key, field, rarity) if param.nil?

      rarity.nil? ? remove(param) : replace(param[:value_range], rarity.to_s)
    end

    private

    def rarity(name)
      value = @params.dig(name, :value).to_s
      return if ['', '-'].include?(value)
      raise Unsupported, "#{name}=#{value}" unless value.match?(/\A[1-5]\z/)

      value.to_i
    end

    # the comments are read as spaces, so that the positions stay the ones of the original text
    def parse
      params = {}
      each_match(text.gsub(/<!--.*?-->/m) { |comment| ' ' * comment.size }, TABLE) do |table|
        body = table[:body]
        raise Unsupported, 'nested wikitext in a skill table' if body.match?(/\{\{|\[\[|<!--/)

        offset = table.begin(:body)
        each_match(body, PARAM) { |match| add_param(params, match, offset) }
      end
      raise Unsupported, 'no skill table' if params.empty?

      params
    end

    def add_param(params, match, offset)
      name = match[:name].strip
      raise Unsupported, "#{name} is set twice" if params.key?(name) && name.match?(/\A(weapon|assist|special|passive)/)

      raw = match[:value]
      start = offset + match.begin(:value) + raw[/\A\s*/].size
      start = offset + match.begin(:value) if raw.strip.empty?
      params[name] = {
        value: raw.strip,
        value_range: start...(start + raw.strip.size),
        range: (offset + match.begin(0))...(offset + match.end(0)),
      }
    end

    def each_match(string, regexp)
      position = 0
      while (match = regexp.match(string, position))
        yield match
        position = match.end(0)
      end
    end

    def replace(range, value)
      text.dup.tap { |copy| copy[range] = value }
    end

    # the parameter goes with the spaces & line break that follow it
    def remove(param)
      raise Unsupported, 'comment next to a rarity to remove' if text[param[:range]].include?('<!--')

      replace(param[:range], '')
    end

    # after the name of the skill (& its default rarity), with the same line break
    def insert(key, field, rarity)
      return text if rarity.nil?

      previous = (field == 'Unlock' && @params["#{key}Default"]) || @params[key]
      raw = text[previous[:range]]
      spaces = raw[/\s*\z/]
      replace(previous[:range], "#{raw}|#{key}#{field}=#{rarity}#{spaces}")
    end
  end
end
