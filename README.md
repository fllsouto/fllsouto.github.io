# fllsouto.github.io

Source of [fllsouto.github.io](https://fllsouto.github.io): the portfolio of Fellipe Souto
(career, projects, free teaching material and services).

Built with Jekyll 4 (no theme) and deployed by GitHub Actions (`.github/workflows/pages.yml`) on every
push to `master`. Tests run before every deploy.

## Content

All content lives in `_data/`. The profile README at
[github.com/fllsouto](https://github.com/fllsouto) is generated from the same files.

| File | Holds |
|---|---|
| `profile.yml` | name, headline, links, about, now, impact, services, education, pt-BR summary |
| `tech.yml` | every technology label → simple-icons slug (`null` = text-only badge) |
| `stack.yml` · `timeline.yml` · `projects.yml` · `teaching.yml` | the page sections |

Every technology label used anywhere must exist in `tech.yml`. The build fails with a message naming
the file, entry and field when data is malformed, and the live page is left unchanged.

## Run locally

Requires Ruby 3.4, Bundler and Node 24+.

```bash
bundle install
bundle exec jekyll serve              # http://127.0.0.1:4000
bundle exec ruby test/run_all.rb      # page + data validation tests
node --test "test/js/*.test.mjs"      # banner module tests
```

## Credits

- Banner inspired by [Filipe Deschamps's Doom fire algorithm playground](https://github.com/filipedeschamps/doom-fire-algorithm) (MIT).
- Fonts: Public Sans, Newsreader, Press Start 2P (SIL Open Font License, see `assets/fonts/`).
- Icons: simple-icons 16.33.0 (CC0-1.0).
