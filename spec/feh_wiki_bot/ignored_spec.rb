# frozen_string_literal: true

RSpec.describe FehWikiBot::Ignored do
  it 'loads the rules of the repo' do
    expect { described_class.load }.not_to raise_error
  end

  it 'refuses the rules without reason, with an unknown key or matching everything' do
    [{ 'slot' => 'weapon' }, { 'slots' => 'weapon', 'reason' => 'x' }, { 'reason' => 'x' }].each do |rule|
      expect { described_class.new([rule]) }.to raise_error(ArgumentError)
    end
  end
end
