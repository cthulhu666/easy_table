# Revival plan

Delete each step when it lands. Last release: 0.0.10 (2018).

## Where it stands (checked 2026-12-20, Ruby 3.4.13, actionview 8.1.4.1)

- Library and suite run on Rails 7.2, 8.0 and 8.1 (78 tests). Ruby >= 3.2.
- CI is one GitHub Actions workflow: Ruby 3.3, 3.4, 4.0 over Rails 7.2, 8.0, 8.1, plus
  `standardrb`. Rails 7.2 on Ruby 4.0 is excluded (upstream does not support the pair).

## Steps

7. **Publish 1.0.0 to RubyGems — Kuba's call.** The version is bumped; the CHANGELOG entry is
   still marked unreleased.
