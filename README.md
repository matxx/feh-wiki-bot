# feh-wiki-bot

Fixes the data of the [Fire Emblem Heroes Wiki](https://feheroes.fandom.com) from the game data
([feh-assets-json](https://github.com/matxx/feh-assets-json)).

It changes precise parameters of existing pages, and does not generate pages.

**It is read-only for now**: no login, and no code to edit the wiki.

## Setup

```sh
bundle install
```

feh-assets-json is read from the clone next to this repo, or from `FEH_ASSETS_JSON_PATH`. It is never updated by the
bot: pull it before.

## Usage

| Command | Role | Output |
|---|---|---|
| `bin/diff` | compares all the hero pages with the game | `data/diff.txt` |
| `bin/plan` | prepares the edits of all the pages to fix | `data/plan.diff` (to review), `data/plan.json` |
| `bin/plan "Uther: Frugal Militarist"` | same, for some units | same |

Reading all the pages takes about 2 minutes, more when the wiki limits the anonymous requests (the bot then waits).

`plan.json` has the revision each edit was made from, so that a page changed in the meantime can be detected.

## What is compared

The rarities of the skills of the heroes (`special1Default`, `passiveA1Unlock`...):

- `Default`: lowest rarity where the skill is equipped when the hero is summoned
- `Unlock`: lowest rarity where the hero knows or can learn the skill

The skills missing on one side are only reported, to be checked by hand.

Not compared, on purpose: the descriptions of the skills. The admins of the wiki format them to be easier to read.

`config/ignored.yml` lists the differences to leave as they are, with the reason.

## Safety

- A page is skipped, with the reason, when its skill tables are not plain `|name=value` parameters.
- After each edit, the page is read again: the planned rarities must be the only differences.

## Tests

```sh
bundle exec rspec    # offline
bundle exec rubocop
```
