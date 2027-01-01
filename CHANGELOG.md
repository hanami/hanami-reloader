# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to [Break Versioning](https://www.taoensso.com/break-versioning).

## [Unreleased]

### Added

### Changed

### Deprecated

### Removed

- Remove support for Rack 2. Hanami Reloader now depends on `rack` `~> 3.0`. (@timriley)

### Fixed

### Security

[Unreleased]: https://github.com/hanami/hanami-reloader/compare/v3.1.0...main

## [3.1.0] - 2026-12-21

### Added

- Reload the app's code in place, instead of restarting the server through Guard. (@afomera in #37 and #43, @timriley in #42 and #43)

    `hanami server` now wraps the app in a Rack middleware that checks the app's source files once per request and reloads via `Hanami::Slice#reload` before dispatching, so the process stays up and requests are served from freshly loaded code.

    Changes to Ruby files, YAML files (such as translations) and templates (in any format) trigger a reload. The middleware watches the directories in `config.reloading.watch_dirs` (`app/`, `config/`, `lib/` and `slices/` by default), and reloads only when `config.reloading.enabled` is true.

    To watch another directory, such as one loaded by a provider with its own Zeitwerk loader, add it to the setting:

    ```ruby
    # config/app.rb
    config.reloading.watch_dirs += ["auth_app"]
    ```

    These settings need Hanami 3.1.
- Render errors raised while reloading on the hanami-webconsole error page, where hanami-webconsole is bundled and `config.render_detailed_errors` is enabled, instead of returning a bare 500. (@afomera in #37, @timriley in #40 and #41)
- Warn (instead of silently doing nothing) when a changed file cannot be applied by a reload (`config/app.rb`, `Gemfile`, `Gemfile.lock`, `.env` files, `config/settings/*.yml`). (@afomera in #37, @timriley in #42)
- Put off a reload while a response is held open (such as a streamed response), and serve requests with the current code until it closes, instead of making every request wait for it. (@afomera in #37)

### Changed

- A `Guardfile` is no longer needed, because code reloading needs no per-app configuration. `hanami install` no longer generates one. Delete your old `Guardfile`, and remove `guard` and `guard-puma` from your `Gemfile` if you listed them there. (@afomera in #37, @timriley in #45)
- With code reloading on, `hanami server` (and so `hanami dev`) chooses its host the same way as Hanami CLI's own `hanami server`: from `--host`, then `HANAMI_HOST`, then localhost in development. So in development, the dev server now listens on localhost only. Set `HANAMI_HOST` or pass `--host` to listen on another address, such as `0.0.0.0` inside a container. (@timriley in #44)
- Support Hanami CLI's move to Dry CLI 2. The `server` command now uses the `stdout` and `stderr` streams from Dry CLI, and no longer overrides `#initialize`. (@afomera in #38, @timriley in #39)

### Removed

- **Breaking:** Remove the `--guardfile` option from `hanami server`. Remove it from your scripts and `Procfile.dev`, if you use it. (@afomera in #37)
- Drop the `guard` and `guard-puma` dependencies, which are no longer used. (@afomera in #37)

[3.1.0]: https://github.com/hanami/hanami-reloader/compare/v3.0.0...v3.1.0

## [3.1.0.rc1] - 2026-11-27

Pre-release. All changes are included in the 3.1.0 notes above. See the [3.1.0.rc1 CHANGELOG](https://github.com/hanami/hanami-reloader/blob/v3.1.0.rc1/CHANGELOG.md) for the notes as released.

[3.1.0.rc1]: https://github.com/hanami/hanami-reloader/compare/v3.0.0...v3.1.0.rc1

## [3.0.0] - 2026-06-30

### Changed

- Require Ruby 3.3 or newer.

[3.0.0]: https://github.com/hanami/hanami-reloader/compare/v2.3.0...v3.0.0

## [3.0.0.rc1] - 2026-06-16

### Changed

- Require Ruby 3.3 or newer.

[3.0.0.rc1]: https://github.com/hanami/hanami-reloader/compare/v2.3.0...v3.0.0.rc1

## [2.3.0] - 2025-11-12

### Changed

- Skip reloading and print a warning if used in production env. (@krzykamil in #32)

[2.3.0]: https://github.com/hanami/hanami-reloader/compare/v2.3.0.beta2...v2.3.0

## [2.3.0.beta2] - 2025-10-17

### Changed

- Pass HANAMI_ENV from ENV to guard-puma in generated `Guardfile`. (@afomera in #33)
- Drop support for Ruby 3.1.

[2.3.0.beta2]: https://github.com/hanami/hanami-reloader/compare/v2.3.0.beta1...v2.3.0.beta2

## [2.3.0.beta1] - 2025-10-03

[2.3.0.beta1]: https://github.com/hanami/hanami-reloader/compare/v2.2.0...v2.3.0.beta1

## [2.2.0] - 2024-11-05

### Added

- Depend on specific minimum guard and guard-puma versions via gemspec. This ensures that certain bundle gem deprecation warnings do not show when running `hanami server`. (@timriley in #30)

[2.2.0]: https://github.com/hanami/hanami-reloader/compare/v2.2.0.rc1...v2.2.0

## [2.2.0.rc1] - 2024-10-29

[2.2.0.rc1]: https://github.com/hanami/hanami-reloader/compare/v2.2.0.beta2...v2.2.0.rc1

## [2.2.0.beta2] - 2024-07-16

[2.2.0.beta2]: https://github.com/hanami/hanami-reloader/compare/v2.2.0.beta1...v2.2.0.beta2

## [2.2.0.beta1] - 2024-07-16

### Changed

- Drop support for Ruby 3.0.

[2.2.0.beta1]: https://github.com/hanami/hanami-reloader/compare/v2.1.0...v2.2.0.beta1

## [2.1.0] - 2024-02-27

[2.1.0]: https://github.com/hanami/hanami-reloader/compare/v2.1.0.rc3...v2.1.0

## [2.1.0.rc3] - 2024-02-16

[2.1.0.rc3]: https://github.com/hanami/hanami-reloader/compare/v2.1.0.rc2...v2.1.0.rc3

## [2.1.0.rc2] - 2023-11-08

[2.1.0.rc2]: https://github.com/hanami/hanami-reloader/compare/v2.1.0.rc1...v2.1.0.rc2

## [2.1.0.rc1] - 2023-11-02

### Fixed

- Ensure to reload app when actions, views, and templates, are touched. (@jodosha)
- Fixed incorrect regular expression in `Guardfile`. (@jodosha)

[2.1.0.rc1]: https://github.com/hanami/hanami-reloader/compare/v2.1.0.beta2...v2.1.0.rc1

## [2.1.0.beta2] - 2023-10-04

### Added

- When running `hanami new`, generate `Guardfile` that excludes static assets from triggering an app reload. (@jodosha)

[2.1.0.beta2]: https://github.com/hanami/hanami-reloader/compare/v2.1.0.beta1...v2.1.0.beta2

## [2.1.0.beta1] - 2023-06-29

[2.1.0.beta1]: https://github.com/hanami/hanami-reloader/compare/v2.0.2...v2.1.0.beta1

## [2.0.2] - 2022-12-25

### Added

- Official support for Ruby 3.2. (@jodosha)

[2.0.2]: https://github.com/hanami/hanami-reloader/compare/v2.0.1...v2.0.2

## [2.0.1] - 2022-12-06

### Fixed

- Ensure `hanami server` to respect HTTP port used in `.env` or the value given as CLI argument (`--port`). (@jodosha)

[2.0.1]: https://github.com/hanami/hanami-reloader/compare/v2.0.0...v2.0.1

## [2.0.0] - 2022-11-22

### Added

- Use Zeitwerk to autoload the gem. (@timriley)
- Generate new apps by requiring `guard-puma` `~> 0.8`. (@jodosha)
- Run bundle install after modifying `Gemfile`. (@timriley)

### Fixed

- Ensure to use the given HTTP port. (@jodosha)

[2.0.0]: https://github.com/hanami/hanami-reloader/compare/v2.0.0.rc1...v2.0.0

## [2.0.0.rc1] - 2022-11-08

### Changed

- Follow `hanami` versioning. (@jodosha)

[2.0.0.rc1]: https://github.com/hanami/hanami-reloader/compare/v1.0.0.beta4...v2.0.0.rc1

## [1.0.0.beta4] - 2022-10-24

### Changed

- Add help message to `hanami server` command. (@jodosha in #14)

[1.0.0.beta4]: https://github.com/hanami/hanami-reloader/compare/v1.0.0.beta3...v1.0.0.beta4

## [1.0.0.beta3] - 2022-09-21

### Added

- Support for Hanami 2.0. (@jodosha)
- Official support for Ruby 3.0 and 3.1. (@jodosha)

### Changed

- Drop support for Ruby: MRI 2.5, 2.6, and 2.7. (@jodosha)

[1.0.0.beta3]: https://github.com/hanami/hanami-reloader/compare/v1.0.0.alpha1...v1.0.0.beta3

## [1.0.0.alpha1] - 2019-01-30

### Added

- Added support for `hanami server --no-code-reloading` to skip code reloading. (@jodosha)
- Added `hanami server --guardfile` option to specify the path to `Guardfile`. It defaults to `Guardfile` at the root of the project. (@jodosha)
- Added support for `hanami generate reloader --puma` to generate Puma specific configuration. (@jodosha)

### Changed

- Drop support for Ruby: MRI 2.3, and 2.4. (@jodosha)
- `hanami generate reloader` generates `Guardfile` (instead of `.hanami.server.guardfile`), with the Guard `:server` group. (@jodosha)
- `hanami server` will look for `Guardfile` at the root of the project instead of `.hanami.server.guardfile`. (@jodosha)

[1.0.0.alpha1]: https://github.com/hanami/hanami-reloader/compare/v0.3.0...v1.0.0.alpha1

## [0.3.0] - 2020-02-10

### Added

- Official support for Ruby 2.7.0. (@jodosha)
- Official support for Ruby 2.6.0. (@jodosha)
- Support for `bundler` 2.0+. (@jodosha)

[0.3.0]: https://github.com/hanami/hanami-reloader/compare/v0.2.1...v0.3.0

## [0.2.1] - 2018-01-23

### Fixed

- Avoid Guard prompt when shutting down the server. (@jodosha)

[0.2.1]: https://github.com/hanami/hanami-reloader/compare/v0.2.0...v0.2.1

## [0.2.0] - 2017-11-24

### Changed

- Use `.hanami.server.guardfile` instead of `Guardfile` to avoid conflicts with other `guard` plugins. (@mereghost)

[0.2.0]: https://github.com/hanami/hanami-reloader/compare/v0.1.0...v0.2.0

## [0.1.0] - 2017-11-01

### Added

- Added Hanami command `hanami generate reloader`. (@jodosha)
- Code reloading based on `guard`. (@jodosha)

[0.1.0]: https://github.com/hanami/hanami-reloader/releases/tag/v0.1.0
