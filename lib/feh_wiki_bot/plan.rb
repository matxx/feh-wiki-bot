# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'open3'
require 'tmpdir'

module FehWikiBot
  # New wikitext of the pages to fix, written in a folder to be reviewed:
  # - plan.diff: unified diff of all the pages
  # - plan.json: for each page, the revision it was made from, its new wikitext & the summary of the edit
  class Plan
    Edit = Data.define(:page, :text, :changes)

    SUMMARY = 'Fix the rarities of the skills (from the game data)'

    attr_reader :edits

    def initialize(results)
      @edits = results.map { |result| edit(result) }
    end

    def write(dir)
      FileUtils.mkdir_p(dir)
      File.write(File.join(dir, 'plan.diff'), edits.map { |edit| unified_diff(edit) }.join("\n"))
      File.write(File.join(dir, 'plan.json'), "#{JSON.pretty_generate(edits.map { |edit| to_h(edit) })}\n")
    end

    private

    def edit(result)
      text = result.changes.reduce(result.page.text) do |current, change|
        SkillTables.new(current).with(change.key, change.field, change.game)
      end
      check!(result, text)
      Edit.new(page: result.page, text:, changes: result.changes)
    end

    # the skills read from the new text must be the old ones with the changes, and nothing else
    def check!(result, text)
      expected = result.tables.entries.map do |entry|
        changes = result.changes.select { |change| change.key == entry.key }
        entry.with(**changes.to_h { |change| [change.field.downcase.to_sym, change.game] })
      end
      return if SkillTables.new(text).entries == expected

      raise "unexpected result for the page #{result.page.title}"
    end

    def unified_diff(edit)
      Dir.mktmpdir do |dir|
        old, new = { 'old' => edit.page.text, 'new' => edit.text }.map do |name, text|
          File.join(dir, name).tap { |path| File.write(path, "#{text}\n") }
        end
        labels = ['-L', "#{edit.page.title} (revision #{edit.page.revision})", '-L', "#{edit.page.title} (plan)"]
        output, error, status = Open3.capture3('diff', '-U1', *labels, old, new)
        raise "diff failed: #{error}" unless status.exitstatus == 1

        output
      end
    end

    def to_h(edit)
      {
        title: edit.page.title,
        page_id: edit.page.id,
        base_revision: edit.page.revision,
        summary: SUMMARY,
        changes: edit.changes.map(&:to_s),
        text: edit.text,
      }
    end
  end
end
