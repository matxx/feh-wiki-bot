# frozen_string_literal: true

require 'json'
require 'time'

module FehWikiBot
  # Publishes the edits of plan.json.
  class Application
    DEFAULT_LIMIT = 5

    attr_reader :edits

    # path: plan.json, log_path: list of the published edits, only: page names (all the pages if empty)
    # The edits already published are left out.
    def initialize(path:, log_path:, only: [], limit: DEFAULT_LIMIT)
      raise ArgumentError, 'the limit must be positive' unless limit.positive?

      plan = JSON.parse(File.read(path))
      unknown = only - plan.map { |edit| edit['title'] }
      raise ArgumentError, "not in the plan: #{unknown.join(', ')}" if unknown.any?

      @log_path = log_path
      plan = plan.select { |edit| only.include?(edit['title']) } if only.any?
      done = published
      @edits = plan.reject { |edit| done.include?(edit.values_at('title', 'base_revision')) }.first(limit)
    end

    def to_s
      edits.map { |edit| [edit['title'], *edit['changes'].map { |change| "  #{change}" }].join("\n") }.join("\n")
    end

    # Yields the title & the result of each edit. Stops at the first error.
    def run(editor)
      edits.each { |edit| yield edit['title'], publish(editor, edit) }
    end

    private

    def publish(editor, edit)
      title, base_revision = edit.values_at('title', 'base_revision')
      page = editor.pages([title])[title]
      return 'skipped: page not found' if page.nil?
      return 'skipped: page changed since the plan' if page.revision != base_revision

      revision = editor.edit(title:, text: edit['text'], summary: edit['summary'], base_revision:)
      log(title:, base_revision:, revision:, date: Time.now.utc.iso8601)
      revision ? "published (revision #{revision})" : 'nothing to change'
    end

    def log(entry) = File.write(@log_path, "#{JSON.generate(entry)}\n", mode: 'a')

    def published
      return [] unless File.exist?(@log_path)

      File.readlines(@log_path).map { |line| JSON.parse(line).values_at('title', 'base_revision') }
    end
  end
end
