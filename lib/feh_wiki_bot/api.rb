# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

module FehWikiBot
  # Requests to the API of the wiki: cookies, delays & retries when the wiki limits the requests
  module Api
    URL = 'https://feheroes.fandom.com/api.php'
    ACTIONS = ['query', 'cargoquery'].freeze
    USER_AGENT = 'wiki-diff/1.0'
    DELAY = 1
    RETRY_DELAYS = [30, 60, 120].freeze

    private

    def tokens(type) = get(action: 'query', meta: 'tokens', type:).fetch('query').fetch('tokens')

    def get(params)
      raise ArgumentError, "forbidden action: #{params[:action]}" unless ACTIONS.include?(params[:action])

      RETRY_DELAYS.each do |delay|
        body = request(params)
        return body if body

        log "rate limited, next try in #{delay} s"
        @sleeper.call(delay)
      end
      request(params) || raise(Wiki::Error, 'rate limited by the wiki, try again later')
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
      raise Wiki::Error, "HTTP #{response.code}" unless response.code == '200'

      body = JSON.parse(response.body)
      return body unless body.key?('error')
      return if ['ratelimited', 'maxlag'].include?(body['error']['code'])

      raise Wiki::Error, body['error']['info']
    end

    def http_get(uri) = send_request(Net::HTTP::Get.new(uri))

    # (only used to log in, and by `Editor`)
    def post(params)
      [*RETRY_DELAYS, nil].each do |delay|
        response = http_post(URI(URL), params.merge(format: 'json'))
        body = parse(response)
        return body if body
        raise Wiki::Error, 'rate limited by the wiki, try again later' if delay.nil?

        log "rate limited, next try in #{delay} s"
        @sleeper.call(delay)
      end
    end

    def http_post(uri, params)
      request = Net::HTTP::Post.new(uri)
      request.set_form_data(params)
      send_request(request)
    end

    def send_request(request)
      request['User-Agent'] = USER_AGENT
      request['Cookie'] = @cookies.map { |name, value| "#{name}=#{value}" }.join('; ') if @cookies.any?
      response = connect(request.uri) { |http| http.request(request) }
      store_cookies(response)
      response
    end

    def store_cookies(response)
      (response.get_fields('set-cookie') || []).each do |cookie|
        name, value = cookie.split(';').first.split('=', 2)
        @cookies[name.strip] = value.to_s.strip
      end
    end

    def connect(uri, &)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 30, read_timeout: 90, &)
    end
  end
end
