# frozen_string_literal: true

require 'yaml'

module FehWikiBot
  # Rules of config/ignored.yml
  class Ignored
    PATH = File.expand_path('../../config/ignored.yml', __dir__)
    KEYS = ['unit', 'skill', 'slot', 'field'].freeze

    def self.load(path = PATH) = new(YAML.safe_load_file(path) || [])

    def initialize(rules)
      rules.each do |rule|
        raise ArgumentError, "rule without reason: #{rule}" if rule['reason'].to_s.empty?
        raise ArgumentError, "unknown key in the rule: #{rule}" if (rule.keys - KEYS - ['reason']).any?
        raise ArgumentError, "rule matching everything: #{rule}" unless rule.keys.intersect?(KEYS)
      end
      @rules = rules
    end

    # reason why the change is ignored, or nil
    def reason(unit, change)
      values = { 'unit' => unit, 'skill' => change.skill, 'slot' => change.slot, 'field' => change.field }
      @rules.find { |rule| rule.except('reason').all? { |key, value| values[key] == value } }&.fetch('reason')
    end
  end
end
