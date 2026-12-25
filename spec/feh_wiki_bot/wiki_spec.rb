# frozen_string_literal: true

RSpec.describe FehWikiBot::Wiki do
  subject(:wiki) { described_class.new(sleeper: ->(seconds) { sleeps << seconds }, log: StringIO.new) }

  let(:sleeps) { [] }

  def response(body, code: '200') = instance_double(Net::HTTPResponse, code:, body: JSON.generate(body))

  it 'waits when the wiki limits the requests' do
    limited = response({ error: { code: 'ratelimited', info: 'slow down' } })
    rows = response({ cargoquery: [{ title: { Page: 'A', TagID: 'PID_A' } }] })
    allow(wiki).to receive(:http_get).and_return(limited, rows)

    expect(wiki.units).to eq [{ 'Page' => 'A', 'TagID' => 'PID_A' }]
    expect(sleeps).to eq [1, 30, 1]
  end

  it 'gives up after several tries' do
    allow(wiki).to receive(:http_get).and_return(response({}, code: '429'))
    expect { wiki.units }.to raise_error(described_class::Error, /rate limited/)
  end

  it 'cannot send anything else than a read request' do
    expect { wiki.send(:get, { action: 'edit' }) }.to raise_error(ArgumentError, /forbidden/)
  end

  it 'ignores the missing pages' do
    pages = {
      '-1' => { title: 'B', missing: '' },
      '1' => { title: 'A', pageid: 1, revisions: [{ revid: 2, slots: { main: { '*' => 'text' } } }] },
    }
    allow(wiki).to receive(:http_get).and_return(response({ query: { pages: } }))
    expect(wiki.pages(['A', 'B'])).to eq('A' => described_class::Page.new(title: 'A', id: 1, revision: 2, text: 'text'))
  end
end
