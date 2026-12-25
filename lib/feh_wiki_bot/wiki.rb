# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

module FehWikiBot
  # Anonymous & read-only client of the API of the Fire Emblem Heroes Wiki.
  # There is no login and no way to edit (cf. `Editor`): only the GET requests of `ACTIONS` can be sent.
  class Wiki
    class Error < StandardError; end

    URL = 'https://feheroes.fandom.com/api.php'
    ACTIONS = ['query', 'cargoquery'].freeze
    USER_AGENT = 'wiki-diff/1.0'

    PAGES_BY_REQUEST = 50
    ROWS_BY_REQUEST = 500
    DELAY = 1
    RETRY_DELAYS = [30, 60, 120].freeze

    Page = Data.define(:title, :id, :revision, :text)

    def initialize(sleeper: ->(seconds) { sleep(seconds) }, log: $stderr)
      @sleeper = sleeper
      @log = log
    end

    # [{ 'Page' => "Alfonse: Prince of Askr", 'TagID' => "PID_アルフォンス", 'IntID' => "1" }] of the playable units
    def units
      rows = []
      loop do
        batch = get(
          action: 'cargoquery', tables: 'Units', fields: '_pageName=Page,TagID,IntID', where: 'TagID LIKE "PID_%"',
          order_by: '_pageID', limit: ROWS_BY_REQUEST, offset: rows.size,
        ).fetch('cargoquery').map { |row| row['title'] }
        rows += batch
        break if batch.size < ROWS_BY_REQUEST
      end
      rows
    end

    # { title => Page }, without the missing pages
    def pages(titles)
      titles.uniq.each_slice(PAGES_BY_REQUEST).with_object({}).with_index(1) do |(slice, res), index|
        @log.puts "pages: #{[index * PAGES_BY_REQUEST, titles.size].min}/#{titles.size}"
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

    private

    def get(params)
      raise ArgumentError, "forbidden action: #{params[:action]}" unless ACTIONS.include?(params[:action])

      RETRY_DELAYS.each do |delay|
        body = request(params)
        return body if body

        @log.puts "rate limited, next try in #{delay} s"
        @sleeper.call(delay)
      end
      request(params) || raise(Error, 'rate limited by the wiki, try again later')
    end

    # nil if rate limited
    def request(params)
      @sleeper.call(DELAY)
      uri = URI(URL)
      uri.query = URI.encode_www_form(params.merge(format: 'json'))
      parse(http_get(uri))
    end

    # nil if rate limited (or if the servers are too busy)
    def parse(response)
      return if ['429', '503'].include?(response.code)
      raise Error, "HTTP #{response.code}" unless response.code == '200'

      body = JSON.parse(response.body)
      return body unless body.key?('error')
      return if ['ratelimited', 'maxlag'].include?(body['error']['code'])

      raise Error, body['error']['info']
    end

    def http_get(uri)
      connect(uri) { |http| http.get(uri.request_uri, 'User-Agent' => USER_AGENT) }
    end

    def connect(uri, &)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 30, read_timeout: 90, &)
    end
  end
end
