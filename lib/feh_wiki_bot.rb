# frozen_string_literal: true

require 'dotenv'

require_relative 'feh_wiki_bot/assets'
require_relative 'feh_wiki_bot/ignored'
require_relative 'feh_wiki_bot/skill_tables'
require_relative 'feh_wiki_bot/unit_diff'
require_relative 'feh_wiki_bot/wiki'
require_relative 'feh_wiki_bot/editor'
require_relative 'feh_wiki_bot/comparison'
require_relative 'feh_wiki_bot/plan'
require_relative 'feh_wiki_bot/application'
require_relative 'feh_wiki_bot/report'

module FehWikiBot
  ROOT = File.expand_path('..', __dir__)
  DATA = File.join(ROOT, 'data')

  def self.load_env = Dotenv.load(File.join(ROOT, '.env'))
end
