# frozen_string_literal: true

RSpec.describe FehWikiBot::Report do
  let(:comparison) do
    instance_double(
      FehWikiBot::Comparison,
      count: 2, results: [], to_fix: [], skipped: { 'Test: Hero' => 'PID_テスト not found in the game' },
    )
  end

  it 'gives the skipped pages in the summary, with the reason' do
    expect(described_class.new(comparison).summary).to end_with(<<~TEXT.chomp)
      1 units skipped
        Test: Hero: PID_テスト not found in the game
    TEXT
  end
end
