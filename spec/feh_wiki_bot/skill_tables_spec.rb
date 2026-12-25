# frozen_string_literal: true

RSpec.describe FehWikiBot::SkillTables do
  subject(:tables) { described_class.new(Fixtures::PAGE) }

  def changed_lines(text)
    old = Fixtures::PAGE.lines(chomp: true)
    new = text.lines(chomp: true)
    [old - new, new - old]
  end

  it 'reads the skills of the page, without the ones of the enemy' do
    expect(tables.entries.map(&:to_h)).to eq [
      { key: 'weapon1', name: 'Iron Sword', default: 1, unlock: 1 },
      { key: 'weapon2', name: 'Falchion (Mystery)', default: 5, unlock: 5 },
      { key: 'special1', name: 'Imbue', default: nil, unlock: 2 },
      { key: 'passiveA1', name: 'Fury 1', default: nil, unlock: 1 },
      { key: 'passiveX1', name: 'Atk Oath Echo', default: nil, unlock: 5 },
    ]
  end

  it 'replaces a rarity' do
    expect(changed_lines(tables.with('passiveA1', 'Unlock', 2))).to eq [['|passiveA1Unlock=1'], ['|passiveA1Unlock=2']]
  end

  it 'fills an empty rarity' do
    expect(changed_lines(tables.with('special1', 'Default', 4))).to eq [['|special1Default='], ['|special1Default=4']]
  end

  it 'removes the line of a rarity' do
    expect(tables.with('weapon2', 'Default', nil)).to eq Fixtures::PAGE.sub("|weapon2Default=5\n", '')
  end

  it 'adds a missing rarity after the name of the skill' do
    expect(tables.with('passiveX1', 'Default', 5))
      .to eq Fixtures::PAGE.sub("Atk Oath Echo\n", "Atk Oath Echo\n|passiveX1Default=5\n")
  end

  it 'supports several parameters on a line' do
    text = '{{Passives Table|passiveA1=Fury 1|passiveA1Unlock=1}}'
    expect(described_class.new(text).with('passiveA1', 'Unlock', 2))
      .to eq '{{Passives Table|passiveA1=Fury 1|passiveA1Unlock=2}}'
  end

  it 'reads "-" as no rarity' do
    tables = described_class.new("{{Weapons Table\n|weapon1=Axe\n|weapon1Default=-\n|weapon1Unlock=5\n}}")
    expect(tables.entries.first).to have_attributes(default: nil, unlock: 5)
  end

  it 'keeps the comments' do
    text = "{{Weapons Table\n|weapon1=Hades Ω\n|weapon1wikiName=Omega <!-- a|weapon1Unlock=4 -->\n|weapon1Unlock=3\n}}"
    tables = described_class.new(text)
    expect(tables.entries.first).to have_attributes(name: 'Hades Ω', unlock: 3)
    expect(tables.with('weapon1', 'Unlock', 5)).to eq text.sub('Unlock=3', 'Unlock=5')
  end

  it 'refuses what it does not understand' do
    [
      'no table',
      '{{Weapons Table|weapon1={{Skill|Axe}}|weapon1Unlock=1}}',
      '{{Weapons Table|weapon1=Axe|weapon1Unlock=1|weapon1Unlock=2}}',
      '{{Weapons Table|weapon1=Axe|weapon1Unlock=6}}',
    ].each do |text|
      expect { described_class.new(text).entries }.to raise_error(described_class::Unsupported)
    end
  end
end
