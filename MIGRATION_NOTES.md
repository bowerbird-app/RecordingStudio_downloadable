# Migration Notes

## Current Requirements

- Ruby 3.3 or newer
- Rails 8.1 or newer
- Recording Studio 7.9.1 (`>= 7.9.1`, `< 8.0` in the gemspec; dummy GitHub tag `v7.17.0`)
- Accessible dummy tag `v0.71.0`, Attachable dummy tag `v0.50.0`, and Root Switchable dummy tag `v0.23.0`
- Cache dummy tag `v0.11.0` (gemspec `>= 0.5`), Logs dummy tag `v0.10.0` (gemspec `>= 0.8.0`), and Metrics dummy tag `v0.12.0`
- Trashable dummy tag `v1.4.0`, Admin dummy tag `v2.35.0`, Orderable dummy tag `v0.13.0`, API dummy tag `v1.34.0`, Moveable dummy tag `v6.2.0`, and Icons dummy tag `v0.6.0`
- MCP dummy tag `v0.58.0` (`~> 0.58`, not a gemspec dependency), Oauth dummy tag `v0.30.0`, and Site Settings dummy tag `v0.7.1`
- FlatPack tag `v0.5.42`
- Public RubyGems and GitHub access for dependency installation

## Verification

Install both bundles and run the complete gem and dummy app test path:

```bash
bundle install
BUNDLE_GEMFILE=test/dummy/Gemfile bundle install
bundle exec rake test:all
```

Run the dummy app from its directory for browser verification:

```bash
cd test/dummy
bin/dev
```

Use the [FlatPack repository](https://github.com/bowerbird-app/flatpack) and the live FlatPack demo linked from the top-level README for current component documentation.
