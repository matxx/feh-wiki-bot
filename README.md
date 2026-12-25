# feh-wiki-bot

Fixes the data of the [Fire Emblem Heroes Wiki](https://feheroes.fandom.com) from the game data
([feh-assets-json](https://github.com/matxx/feh-assets-json)).

It changes precise parameters of existing pages, and does not generate pages.

Only `bin/apply` can edit the wiki, after a confirmation. The other commands are read-only.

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
| `bin/apply` | publishes the edits of the plan, 5 pages at most | the wiki, `data/applied.jsonl` |
| `bin/apply --limit 20` | same, with another limit | same |
| `bin/apply "Uther: Frugal Militarist"` | same, for some units | same |

All the commands log in with the [bot password](https://feheroes.fandom.com/wiki/Special:BotPasswords) of `.env`
(cf. `.env.example`), which raises the rate limits. Without it, `bin/diff` & `bin/plan` are anonymous (slower), and
`bin/apply` refuses to run.

Reading all the pages takes a minute or more: the bot waits when the wiki limits the requests.

`plan.json` has the revision each edit was made from: `bin/apply` skips the pages changed in the meantime, including
the ones already fixed. It can then be run again until the plan is done. Run `bin/plan` again for the pages changed by
someone else.

## What is compared

The rarities of the skills of the heroes (`special1Default`, `passiveA1Unlock`...):

- `Default`: lowest rarity where the skill is equipped when the hero is summoned
- `Unlock`: lowest rarity where the hero knows or can learn the skill

The skills missing on one side are only reported, to be checked by hand.

Not compared, on purpose: the descriptions of the skills. The admins of the wiki format them to be easier to read.

`config/ignored.yml` lists the differences to leave as they are, with the reason.

## Safety

- A page is skipped, with the reason, when its skill tables are not plain `|name=value` parameters.
- The new wikitext of each page is parsed again: the planned rarities must be the only differences.
- `bin/apply` lists the edits and asks for a confirmation, waits 1 second before each edit, never creates a page, and
  stops at the first error.
- Its edits have the `automated` tag and a summary starting with "Bot: ".

## Tests

```sh
bundle exec rspec    # offline
bundle exec rubocop
```
