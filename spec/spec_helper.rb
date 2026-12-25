# frozen_string_literal: true

require 'net/http'
require_relative '../lib/feh_wiki_bot'
require_relative 'support/fixtures'

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random
  config.include Fixtures

  # the specs must never reach the wiki (or any other server)
  config.before { allow(Net::HTTP).to receive(:start).and_raise('network access is forbidden in specs') }
end
