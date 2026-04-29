# CLAUDE.md

Guidance for Claude Code working inside `meta_control_client`. Read this
before making changes.

## Project

`meta_control_client` is an open-source Rails engine + Ruby library
that integrates a host Rails app with a [Meta Control][mc] server.

Two surfaces in one gem:
- **Library** (`lib/meta_control_client/`): `Client`, `Configuration`,
  `Errors`. Loadable in any Ruby process; no Rails required.
- **Engine** (`app/`, `config/routes.rb`, `lib/meta_control_client/engine.rb`):
  mounts at `/meta_control` in a host Rails app. Auto-loaded only when
  `Rails::Engine` is defined — see `lib/meta_control_client.rb`.

The engine proxies same-origin browser traffic from the host app to MC
server-to-server, so the host's own auth/CSRF/logging stack applies and
the API key never reaches the browser.

[mc]: ../meta-control

## Status

Currently `0.1.0` — **Spike A + Spike B**. What works end-to-end:

Library (no Rails required):
- `MetaControlClient::Configuration` with strict validation.
- `MetaControlClient::Client#post_feedback` — Bearer auth,
  `Idempotency-Key` header, full HTTP error → typed-error mapping.
- `MetaControlClient::Client#get_drawer` — returns MC-rendered HTML.
- `MetaControlClient::Client#health` — boot-time probe.

Rails engine (mounted at `/meta_control`):
- `GET /meta_control/drawer` proxies to MC's `/api/v1/drawer`,
  returns the fragment, falls back to a minimal feedback form on
  any MC error.
- `POST /meta_control/feedbacks` posts to MC's `/api/v1/feedbacks`;
  default mode is async via `DeliverFeedbackJob` (5x polynomial
  retry on transport errors).
- View helper `meta_control_drawer` renders the offcanvas shell;
  vanilla-JS `fetch` + `innerHTML` fills the body.

Both spikes are covered by `spec/lib/` (lib unit specs) and
`spec/requests/` (engine request specs against the `spec/dummy/`
Rails 8 host app — deliberately non-Turbo).

## Where decisions live

The full design is in the host project:

- **Brainstorm + board approval:**
  `../meta-control/docs/plans/2026_04_app_integration/brainstorm.md`
- **Engineer-facing design:**
  `../meta-control/docs/plans/2026_04_app_integration/01_design.md`

If you need to know *why* the gem is shaped this way (Bearer not HMAC,
Model 2 drawer, AdminUser-owned keys, no end-user identity bridging),
read those — don't re-derive from the code.

## Locked decisions you must not break

These came from the board (2026-04-29). Re-relitigating them is out
of scope for normal work:

- ❌ **No end-user identity bridging.** The gem must never POST a
  `user.email` / `user.id` block to MC. The §8 schema in `01_design.md`
  has no `user` field — keep it that way.
- ✅ **Token format:** `mc_<env>_<hex>` where env ∈ {`prod`, `int`,
  `dev`}. `Configuration#validate!` enforces this. Don't loosen.
- ✅ **Server-to-server only.** API key lives in env, never in the
  browser. Don't add a JS path that calls MC directly.
- ✅ **Idempotency-Key auto-UUID per call.** Override only for
  caller-driven retries. MC dedupes on `(api_key_id, idempotency_key)`
  for 24h.
- ✅ **CSS scoped under `.mc-drawer-root`.** All styles must stay
  isolated — never style bare elements like `button` or `aside`.

## Layout cheat sheet

```
lib/meta_control_client.rb               # entrypoint; wires up Configuration + Client
lib/meta_control_client/version.rb       # SemVer
lib/meta_control_client/configuration.rb # config + validate! + redacted #inspect
lib/meta_control_client/client.rb        # Faraday-based S2S, the Spike A core
lib/meta_control_client/errors.rb        # typed errors (Auth/Validation/RateLimited/Transport)
lib/meta_control_client/engine.rb        # Rails::Engine, only loaded under Rails
lib/meta_control_client/context.rb       # controller concern; helper-method exposure
lib/meta_control_client/helpers.rb       # `meta_control_drawer` view helper

app/controllers/meta_control_client/
  application_controller.rb              # context_payload builder, namespace_for
  drawer_controller.rb                   # GET /meta_control/drawer (stub today)
  feedbacks_controller.rb                # POST /meta_control/feedbacks (stub today)

app/jobs/meta_control_client/
  deliver_feedback_job.rb                # async retry path (5x polynomial)

app/assets/javascripts/meta_control_client.js   # vanilla ES2017 drawer JS, ~80 LOC
app/assets/stylesheets/meta_control_client.css  # isolated styles, .mc-drawer-root

config/routes.rb                         # engine routes (commented out until 0.2)

lib/generators/meta_control_client/install/  # `rails g meta_control_client:install`

spec/spec_helper.rb                      # WebMock-based, no net allowed
spec/rails_helper.rb                     # spec_helper + Rails dummy + reload_routes
spec/dummy/                              # minimal Rails 8 host app (no Hotwire)
spec/support/stub_meta_control.rb        # `configure_client!`, `stub_post_feedbacks`, etc.
spec/lib/.../client_spec.rb              # Spike A — feedback POST matrix
spec/lib/.../client_drawer_spec.rb       # Spike B — drawer fetch matrix
spec/requests/drawer_spec.rb             # GET /meta_control/drawer end-to-end
spec/requests/feedbacks_spec.rb          # POST /meta_control/feedbacks (sync + async)
spec/requests/shell_spec.rb              # offcanvas helper integration
```

## Spec helper structure

Two helpers to manage the load-order trap below:

- **`spec_helper.rb`** — webmock + RSpec config. Does NOT require
  `meta_control_client` (see "Engine load order" below). Use this for
  lib-only specs that don't need Rails.
- **`rails_helper.rb`** — boots the dummy Rails app (which loads MC
  and the engine), then includes `spec_helper.rb`. Use this for
  request specs and anything else that touches the engine.

Lib specs explicitly `require "meta_control_client"` at the top.

## Engine load order (Rails 8 + Zeitwerk gotcha)

Some gotchas you'll trip over if you reshuffle the spec helpers:

- The gem entrypoint conditionally loads the engine: `require_relative
  "meta_control_client/engine" if defined?(Rails)`. Without that, lib
  specs would fail trying to load railties' `Engine#isolate_namespace`
  before ActionDispatch is available.
- If a lib spec runs before any Rails-aware spec in the same rspec
  process, `meta_control_client.rb` is marked loaded with the engine
  conditional skipped. A subsequent `require "meta_control_client"`
  is a Ruby no-op — engine never loads.
- Fix: `spec/dummy/config/application.rb` explicitly does
  `require "meta_control_client/engine"` after `require "rails"`. This
  bypasses the no-op (different file path) and ensures the engine
  class exists *before* `Rails.application.initialize!` runs — so
  the engine's initializers fire and routes mount correctly.

If you see a 404 on `/meta_control/...` in a request spec, this is
the first place to look.

## Conventions

- **Faraday 2.x.** Use the new-style request middleware
  (`c.request :authorization, "Bearer", token`), not the deprecated
  v1 API.
- **No Rails dependency in `lib/`** beyond what's strictly needed.
  `engine.rb` is the only file that requires `rails/engine`. Don't
  add `require "rails"` elsewhere in `lib/`.
- **Errors are *always* typed.** Anything that escapes from `Client`
  must be a subclass of `MetaControlClient::Errors::Error`. Wrap
  Faraday exceptions via the `perform` helper.
- **Tokens are redacted in logs.** `Configuration#inspect` masks
  `api_key`. If you add new logging in `Client`, never log the raw
  token — use `config.inspect` or redact manually.
- **HAML for views.** Matches the host project (`meta-control`) which
  is HAML throughout. Don't introduce ERB partials.
- **One job, one canonical path.** ActiveJob jobs live under
  `app/jobs/meta_control_client/` only. The 01_design `lib/.../jobs/`
  duplicate path is not used; `app/jobs/` is autoloaded by Rails.

## Testing

- `bundle exec rspec` — 20 examples, all green at HEAD.
- `spec/support/stub_meta_control.rb` provides `configure_client!`
  (sets a valid test config) and `stub_post_feedbacks` /
  `stub_get_drawer` / `stub_get_health` helpers. Use these instead of
  bare `WebMock.stub_request` so the URL constants stay in one place.
- `WebMock.disable_net_connect!(allow_localhost: false)` is on.
  Specs that need real network are not allowed.
- `MetaControlClient.reset!` runs in a `before(:each)` — your specs
  start with no configuration. Call `configure_client!` to set one up.

## Adding a new endpoint

If you're adding (say) `POST /api/v1/events`:

1. Add a method to `Client` that follows the same shape as
   `post_feedback`: `perform { connection.post(...) }`, then
   `handle_json(response)`. Send `Idempotency-Key` if it's a write.
2. Add stub helpers to `spec/support/stub_meta_control.rb`.
3. Add a spec under `spec/lib/meta_control_client/client_spec.rb`
   covering: happy path, 401, 403, 422, 429, 5xx, connection failure,
   timeout. Match the existing `post_feedback` matrix.
4. Update `CHANGELOG.md` under `[Unreleased]`.

If the endpoint is browser-driven (engine controller proxying to MC):
also add a controller under `app/controllers/meta_control_client/`,
wire it into `config/routes.rb`, and write a request spec in
`spec/requests/`.

## Releasing

Don't release until the board work-stream gives the green light. When
that happens:

1. Update `CHANGELOG.md` — move `[Unreleased]` to `[VERSION] - DATE`.
2. Bump `lib/meta_control_client/version.rb`.
3. `bundle exec rspec` must be green.
4. `gem build meta_control_client.gemspec`, then `gem push *.gem`.

Pre-1.0, breaking changes are allowed in minor versions but should be
called out in the changelog. After 1.0, the `mc.context/v1` schema is
frozen — never break it; bump to `v2` instead and accept both for at
least one minor release.

## Quality gates

Before declaring work done on a change:

1. `bundle exec rspec` — all green.
2. New error paths covered by specs.
3. `CHANGELOG.md` updated.
4. No new logged secrets (grep for `api_key` in logging code).

## What this gem deliberately does *not* do

Per board decisions — refuse if asked to add any of these without an
explicit follow-up brainstorm:

- ❌ End-user identity tracking / email mapping.
- ❌ Browser → MC direct calls (CORS path).
- ❌ Webhook / push from MC → host app.
- ❌ HMAC request signing (Bearer is the v1 choice).
- ❌ Replacement for Sentry / Mattermost / GitLab sync.
- ❌ Hard dependency on Bootstrap, Turbo, Stimulus, or jQuery in the
  host app.
