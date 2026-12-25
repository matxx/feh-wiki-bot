# frozen_string_literal: true

module FehWikiBot
  # Text report of a comparison
  class Report
    def initialize(comparison)
      @comparison = comparison
    end

    def to_s
      [
        summary,
        section('To fix', @comparison.to_fix, &:changes),
        section('Skills only on the wiki (check by hand)', with(:only_on_wiki)) { |r| r.diff.only_on_wiki },
        section('Skills only in the game (check by hand)', with(:only_in_game)) { |r| r.diff.only_in_game },
        skipped,
      ].compact.join("\n\n") << "\n"
    end

    def summary
      ignored = @comparison.results.flat_map { |result| result.ignored.values }
      lines = [
        "#{@comparison.count} units compared",
        "#{@comparison.to_fix.sum { |r| r.changes.size }} rarities to fix on #{@comparison.to_fix.size} pages",
        "#{ignored.size} ignored differences",
      ]
      lines += ignored.tally.map { |reason, count| "  #{count}: #{reason}" }
      (lines << "#{@comparison.skipped.size} units skipped").join("\n")
    end

    private

    def with(list) = @comparison.results.select { |result| result.diff.public_send(list).any? }

    def section(title, results)
      return if results.empty?

      blocks = results.map { |result| [result.page.title, *yield(result).map { |line| "  #{line}" }].join("\n") }
      "## #{title}\n\n#{blocks.join("\n")}"
    end

    def skipped
      return if @comparison.skipped.empty?

      "## Skipped\n\n#{@comparison.skipped.map { |page, reason| "#{page} -> #{reason}" }.join("\n")}"
    end
  end
end
