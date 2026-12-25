# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

RSpec.describe FehWikiBot::Assets do
  around do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      example.run
    end
  end

  def write(folder, rows)
    path = File.join(@dir, 'files/assets', folder)
    FileUtils.mkdir_p(path)
    File.write(File.join(path, 'a.json'), JSON.generate(rows))
  end

  before do
    slots = ->(hash) { Array.new(15) { |slot| hash[slot] } }
    skills = [{}, { 14 => 'SID_R' }, { 7 => 'SID_W' }, { 0 => 'SID_W' }, { 0 => 'SID_W', 6 => 'SID_E' }].map(&slots)
    write('Common/SRPG/Person', [{ 'id_tag' => 'PID_A', 'id_num' => 7, 'skills' => skills }])
    write('Common/SRPG/Skill', ['R', 'W', 'E'].map { |x| { 'id_tag' => "SID_#{x}", 'name_id' => "MSID_#{x}" } })
    write('USEN/Message/Data', ['R', 'W', 'E'].map { |x| { 'key' => "MSID_#{x}", 'value' => "Skill #{x}" } })
  end

  it 'gives the lowest rarities, the Echo skill (slot 6) being equipped' do
    assets = described_class.new(@dir)
    expect(assets.skills_of(assets.person('PID_A'))).to contain_exactly(
      game_skill('Skill R', nil, 2), game_skill('Skill W', 4, 3), game_skill('Skill E', 5, 5),
    )
  end

  it 'falls back on the IntID' do
    assets = described_class.new(@dir)
    expect(assets.person('PID_OTHER', '7')).to include('id_tag' => 'PID_A')
    expect(assets.person('PID_OTHER', '8')).to be_nil
  end
end
