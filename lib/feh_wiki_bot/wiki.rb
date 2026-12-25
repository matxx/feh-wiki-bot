# frozen_string_literal: true

require_relative 'api'

module FehWikiBot
  # Read-only client of the API of the Fire Emblem Heroes Wiki (cf. `Editor` to edit).
  # Logging in is optional: it only raises the rate limits.
  class Wiki
    class Error < StandardError; end

    include Api

    PAGES_BY_REQUEST = 50
    ROWS_BY_REQUEST = 500

    Page = Data.define(:title, :id, :revision, :text)

    def initialize(sleeper: ->(seconds) { sleep(seconds) }, log: $stderr)
      @sleeper = sleeper
      @log = log
      @cookies = {}
    end

    # logged in with the bot password of the environment (cf. .env.example), else anonymous
    def self.connect(env: ENV, **)
      username, password = ['WIKIBOT_USERNAME', 'WIKIBOT_PASSWORD'].map { |name| env.fetch(name, '') }
      wiki = new(**)
      if username.empty? || password.empty?
        wiki.log 'anonymous requests: WIKIBOT_USERNAME & WIKIBOT_PASSWORD are not set'
      else
        wiki.log_in(username, password)
      end
      wiki
    end

    def log(message) = @log.puts(message)

    # with a bot password (cf. Special:BotPasswords)
    def log_in(username, password)
      token = tokens('login').fetch('logintoken')
      result = post(action: 'login', lgname: username, lgpassword: password, lgtoken: token).fetch('login')
      return log("logged in as #{username}") if result['result'] == 'Success'

      raise Error, "login failed: #{result['reason'] || result['result']}"
    end

    # [{ 'Page' => "Alfonse: Prince of Askr", 'TagID' => "PID_アルフォンス", 'IntID' => "1" }] of the playable units
    def units
      log 'listing the heroes...'
      rows = []
      loop do
        batch = get(
          action: 'cargoquery', tables: 'Units', fields: '_pageName=Page,TagID,IntID', where: 'TagID LIKE "PID_%"',
          order_by: '_pageID', limit: ROWS_BY_REQUEST, offset: rows.size,
        ).fetch('cargoquery').map { |row| row['title'] }
        rows += batch
        break if batch.size < ROWS_BY_REQUEST

        log "heroes: #{rows.size} found, listing the next ones..."
      end
      log "heroes: #{rows.size} found"
      rows
    end

    # { title => Page }, without the missing pages
    def pages(titles)
      titles.uniq.each_slice(PAGES_BY_REQUEST).with_object({}).with_index(1) do |(slice, res), index|
        if titles.size > PAGES_BY_REQUEST
          log "downloading the pages: #{[index * PAGES_BY_REQUEST, titles.size].min}/#{titles.size}"
        end
        get(
          action: 'query', titles: slice.join('|'), prop: 'revisions', rvprop: 'content|ids', rvslots: 'main',
        ).fetch('query').fetch('pages').each_value do |page|
          revision = page['revisions']&.first
          next if revision.nil?

          res[page['title']] = Page.new(
            title: page['title'], id: page['pageid'], revision: revision['revid'],
            text: revision.dig('slots', 'main', '*'),
          )
        end
      end
    end
  end
end
