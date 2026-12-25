# frozen_string_literal: true

require 'tmpdir'

RSpec.describe FehWikiBot::Application do
  let(:editor) { instance_double(FehWikiBot::Editor) }

  around do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      example.run
    end
  end

  before do
    plan = ['A', 'B', 'C'].map do |title|
      { title:, base_revision: 10, summary: 'Fix', changes: ['Fury 1: 1 -> 2'], text: "new #{title}" }
    end
    File.write(File.join(@dir, 'plan.json'), JSON.generate(plan))
    allow(editor).to receive(:pages) { |titles| titles.to_h { |title| [title, wiki_page(title:)] } }
    allow(editor).to receive(:edit).and_return(11)
  end

  def application(**)
    described_class.new(path: File.join(@dir, 'plan.json'), log_path: File.join(@dir, 'applied.jsonl'), **)
  end

  def run(application)
    results = {}
    application.run(editor) { |title, result| results[title] = result }
    results
  end

  it 'publishes the edits, within the limit, then the next ones' do
    expect(run(application(limit: 2)).keys).to eq ['A', 'B']
    expect(editor).to have_received(:edit).with(title: 'A', text: 'new A', summary: 'Fix', base_revision: 10)
    expect(run(application(limit: 2))).to eq('C' => 'published (revision 11)')
    expect(application.edits).to be_empty
  end

  it 'skips the pages changed since the plan' do
    allow(editor).to receive(:pages).and_return('A' => wiki_page(title: 'A').with(revision: 12))
    expect(run(application(only: ['A']))).to eq('A' => 'skipped: page changed since the plan')
    expect(editor).not_to have_received(:edit)
  end

  it 'stops at the first error' do
    allow(editor).to receive(:edit).and_raise(FehWikiBot::Wiki::Error)
    expect { run(application) }.to raise_error(FehWikiBot::Wiki::Error)
    expect(editor).to have_received(:edit).once
  end

  it 'refuses the pages out of the plan' do
    expect { application(only: ['D']) }.to raise_error(ArgumentError, /not in the plan: D/)
  end
end
