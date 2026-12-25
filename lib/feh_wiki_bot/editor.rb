# frozen_string_literal: true

module FehWikiBot
  # Client that can log in & edit the existing pages of the wiki.
  class Editor < Wiki
    EDIT_DELAY = 10

    def initialize(...)
      super
      @cookies = {}
    end

    # with a bot password (cf. Special:BotPasswords)
    def log_in(username, password)
      token = tokens('login').fetch('logintoken')
      result = post(action: 'login', lgname: username, lgpassword: password, lgtoken: token).fetch('login')
      return if result['result'] == 'Success'

      raise Error, "login failed: #{result['reason'] || result['result']}"
    end

    # Returns the new revision, or nil if the page already had this text.
    # Only the refused requests are sent again: after a network error, the edit may have been saved.
    def edit(title:, text:, summary:, base_revision:)
      @sleeper.call(EDIT_DELAY)
      params = {
        action: 'edit', title:, text:, summary:, baserevid: base_revision,
        nocreate: 1, bot: 1, assert: 'user', maxlag: 5, token: csrf_token,
      }
      result = post(params).fetch('edit')
      raise Error, "edit refused: #{result}" unless result['result'] == 'Success'

      result['newrevid']
    end

    private

    def csrf_token = @csrf_token ||= tokens('csrf').fetch('csrftoken')
    def tokens(type) = get(action: 'query', meta: 'tokens', type:).fetch('query').fetch('tokens')

    def post(params)
      [*RETRY_DELAYS, nil].each do |delay|
        response = http_post(URI(URL), params.merge(format: 'json'))
        body = parse(response)
        return body if body
        raise Error, 'rate limited by the wiki, try again later' if delay.nil?

        @log.puts "rate limited, next try in #{delay} s"
        @sleeper.call(delay)
      end
    end

    def http_get(uri) = send_request(Net::HTTP::Get.new(uri))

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
  end
end
