# frozen_string_literal: true

RSpec.describe FehWikiBot::Editor do
  subject(:editor) { described_class.new(sleeper: ->(seconds) { sleeps << seconds }, log: StringIO.new) }

  let(:sleeps) { [] }
  let(:requests) { [] }
  let(:responses) { [] }

  before do
    http = instance_double(Net::HTTP)
    allow(http).to receive(:request) do |request|
      requests << request
      responses.shift
    end
    allow(Net::HTTP).to receive(:start) { |*, **, &block| block.call(http) }
  end

  def response(body, cookies: nil, code: '200')
    instance_double(Net::HTTPResponse, code:, body: JSON.generate(body), get_fields: cookies)
  end

  def params(request) = URI.decode_www_form(request.body).to_h
  def csrf = response({ query: { tokens: { csrftoken: 'C+\\' } } })
  def success = response({ edit: { result: 'Success', newrevid: 11 } })
  def edit = editor.edit(title: 'Líf: Swordsman', text: "a=1&b\nΩ", summary: 'Fix', base_revision: 10)

  it 'logs in, then edits with the cookies' do
    responses.push(
      response({ query: { tokens: { logintoken: 'L+\\' } } }, cookies: ['session=1; path=/; HttpOnly']),
      response({ login: { result: 'Success' } }, cookies: ['session=2; path=/', 'user=Me; secure']),
      csrf, success,
    )
    editor.log_in('Me@bot', 'secret')

    expect(edit).to eq 11
    expect(requests.map { |request| request['Cookie'] }).to eq [nil, 'session=1', *(['session=2; user=Me'] * 2)]
    expect(params(requests[1])).to include('lgname' => 'Me@bot', 'lgpassword' => 'secret', 'lgtoken' => 'L+\\')
    expect(params(requests[3])).to include(
      'action' => 'edit', 'title' => 'Líf: Swordsman', 'text' => "a=1&b\nΩ", 'baserevid' => '10', 'nocreate' => '1',
      'assert' => 'user', 'token' => 'C+\\', 'summary' => 'Bot: Fix', 'tags' => 'automated',
    )
  end

  it 'raises when the login fails' do
    responses.push(
      response({ query: { tokens: { logintoken: 'L' } } }),
      response({ login: { result: 'Failed', reason: 'wrong password' } }),
    )
    expect { editor.log_in('Me@bot', 'x') }.to raise_error(FehWikiBot::Wiki::Error, /wrong password/)
  end

  it 'sends the edit again when it was refused by the rate limit' do
    responses.push(csrf, response({ error: { code: 'ratelimited', info: 'x' } }), success)
    expect(edit).to eq 11
    expect(sleeps).to include(described_class::EDIT_DELAY, 30)
  end

  it 'raises when the edit is refused' do
    refusals = [{ error: { code: 'protectedpage', info: 'protected' } }, { edit: { result: 'Failure', captcha: {} } }]
    refusals.each do |body|
      responses.push(csrf, response(body))
      editor.instance_variable_set(:@csrf_token, nil)
      expect { edit }.to raise_error(FehWikiBot::Wiki::Error)
    end
  end
end
