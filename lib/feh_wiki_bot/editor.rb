# frozen_string_literal: true

module FehWikiBot
  # Client that can edit the existing pages of the wiki (once logged in).
  class Editor < Wiki
    EDIT_DELAY = 1

    # same marks as the other bots of the wiki, the tag is defined in Special:Tags
    SUMMARY_PREFIX = 'Bot: '
    TAG = 'automated'

    # Returns the new revision, or nil if the page already had this text.
    # Only the refused requests are sent again: after a network error, the edit may have been saved.
    def edit(title:, text:, summary:, base_revision:)
      @sleeper.call(EDIT_DELAY)
      params = {
        action: 'edit', title:, text:, summary: "#{SUMMARY_PREFIX}#{summary}", tags: TAG, baserevid: base_revision,
        nocreate: 1, bot: 1, assert: 'user', maxlag: 5, token: csrf_token,
      }
      result = post(params).fetch('edit')
      raise Error, "edit refused: #{result}" unless result['result'] == 'Success'

      result['newrevid']
    end

    private

    def csrf_token = @csrf_token ||= tokens('csrf').fetch('csrftoken')
  end
end
