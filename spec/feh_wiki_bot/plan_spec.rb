# frozen_string_literal: true

require 'tmpdir'

RSpec.describe FehWikiBot::Plan do
  let(:assets) { instance_double(FehWikiBot::Assets) }
  let(:ignored) { FehWikiBot::Ignored.new([{ 'slot' => 'passiveX', 'field' => 'Default', 'reason' => 'echo' }]) }
  let(:units) { [{ 'Page' => 'Test: Hero', 'TagID' => 'PID_テスト', 'IntID' => '1' }] }
  let(:comparison) { compare(wiki_page) }

  before do
    allow(assets).to receive(:person).and_return({})
    allow(assets).to receive(:skills_of).and_return(game_skills)
  end

  def compare(page) = FehWikiBot::Comparison.new(units:, pages: { 'Test: Hero' => page }, assets:, ignored:)

  it 'finds the differences' do
    result = comparison.to_fix.first
    expect(result.changes.map(&:to_s)).to eq [
      'Falchion (Mystery) (weapon2Default): 5 -> -',
      'Imbue (special1Default): - -> 4',
      'Imbue (special1Unlock): 2 -> 3',
      'Fury 1 (passiveA1Unlock): 1 -> 2',
    ]
    expect(result.ignored.values).to eq ['echo']
  end

  it 'reports the skills to check by hand' do
    allow(assets).to receive(:skills_of).and_return([*game_skills.drop(1), game_skill('New Skill', nil, 5)])
    expect(comparison.results.first.diff).to have_attributes(only_on_wiki: ['Iron Sword'], only_in_game: ['New Skill'])
  end

  it 'skips the pages it cannot read' do
    comparison = compare(wiki_page(text: 'empty'))
    expect(comparison.skipped).to eq('Test: Hero' => 'unsupported wikitext: no skill table')
  end

  it 'gives a page without differences left, apart from the ignored ones' do
    edit = described_class.new(comparison.to_fix).edits.first
    expect(compare(wiki_page(text: edit.text)).to_fix).to be_empty
  end

  it 'writes the diff & the edits' do
    Dir.mktmpdir do |dir|
      described_class.new(comparison.to_fix).write(dir)
      expect(File.read(File.join(dir, 'plan.diff'))).to include("-|passiveA1Unlock=1\n+|passiveA1Unlock=2\n")
      expect(JSON.parse(File.read(File.join(dir, 'plan.json'))).first)
        .to include('title' => 'Test: Hero', 'base_revision' => 10)
    end
  end
end
