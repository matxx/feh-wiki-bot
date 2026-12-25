# frozen_string_literal: true

module Fixtures
  PAGE = <<~WIKITEXT.chomp
    {{Hero Infobox
    |Name=Test
    |TagID=テスト
    }}
    ==Skills==
    ===Weapons===
    {{Weapons Table
    |weapon1=Iron Sword
    |weapon1Default=1
    |weapon1Unlock=1
    |weapon2=Falchion (Mystery)
    |weapon2Default=5
    |weapon2Unlock=5
    |hasEnemy=1
    }}
    ===Assists===
    {{Assists Table}}
    ===Enemy Assists===
    {{Assists Table/enemy
    |assist1=Dance
    }}
    ===Specials===
    {{Specials Table
    |special1=Imbue
    |special1Default=
    |special1Unlock=2
    }}
    ===Passives===
    {{Passives Table
    |passiveA1=Fury 1
    |passiveA1Unlock=1
    |passiveX1=Atk Oath Echo
    |passiveX1Unlock=5
    }}
    {{Heroes Navbox}}
  WIKITEXT

  def game_skill(name, default, unlock) = FehWikiBot::Assets::Skill.new(name:, default:, unlock:)

  def game_skills
    [
      game_skill('Iron Sword', 1, 1), game_skill('Falchion', nil, 5), game_skill('Imbue', 4, 3),
      game_skill('Fury 1', nil, 2), game_skill('Atk Oath Echo', 5, 5),
    ]
  end

  def wiki_page(title: 'Test: Hero', text: PAGE) = FehWikiBot::Wiki::Page.new(title:, id: 1, revision: 10, text:)
end
