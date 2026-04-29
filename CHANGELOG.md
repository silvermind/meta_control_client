# Changelog

All notable changes to `meta_control_client` are recorded here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- Initial gem skeleton (Spike A + Spike B scope).
- `MetaControlClient::Client#post_feedback` with Bearer auth and
  `Idempotency-Key` header support.
- `MetaControlClient::Client#get_drawer` returning the MC-rendered
  HTML fragment.
- `MetaControlClient::Client#health` for boot-time probing.
- `MetaControlClient::Configuration` with strict validation
  (`mc_<env>_<hex>` token format, required fields).
- Engine wired up at `/meta_control` with `DrawerController` and
  `FeedbacksController` — same-origin browser endpoints that proxy
  to MC server-to-server. Async feedback delivery via ActiveJob
  (`DeliverFeedbackJob`), 5x polynomial retry on transport errors.
- View helper `meta_control_drawer` rendering an offcanvas shell
  + vanilla JS that `fetch`-injects the MC fragment into the page.
- Fallback partial rendered when MC is unreachable: a minimal
  feedback form so the user never sees a broken drawer.
- Install generator: `rails g meta_control_client:install`.
- Dummy Rails 8 host app under `spec/dummy/` (intentionally
  non-Turbo) for engine-level request specs.

### Changed
- View partials are now ERB instead of HAML — removes the `haml`
  runtime dep and broadens host-app compatibility.

[Unreleased]: https://github.com/example/meta_control_client/compare/v0.0.0...HEAD
