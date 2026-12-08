---
name: flutter
description: Production Flutter conventions for widget design, layout, theming, navigation, async and lifecycle, performance, platform integration, localization, accessibility and testing. Use when writing, changing or reviewing Dart/Flutter UI code or app structure.
metadata:
  version: '2.0.0'
  author: Smart Guide skill library
  smartguide-match-any: 'flutter'
---

# Flutter

Follow the project's existing structure, state-management library, router and lint rules (`analysis_options.yaml`) first. These rules fill the gaps.

## Project structure

- Feature-first: `lib/features/<feature>/{presentation,application|domain,data}/`, shared code in `lib/core/` (theme, routing, networking, errors, utils). Do not create a new top-level layout in an existing app.
- One public widget per file; file names `snake_case.dart`, types `UpperCamelCase`, members `lowerCamelCase`.
- Keep `main.dart` thin: bootstrap (bindings, error handlers, DI, `runApp`). Flavors/environments via `--dart-define`/`--dart-define-from-file`, never by editing code.

## Widgets

- Prefer small, composable `StatelessWidget`s. Extract a widget class (not a method returning a widget) once a `build` method passes ~80 lines or a subtree rebuilds on its own.
- `const` constructors and instances everywhere possible; mark fields `final`.
- `build` must be pure and cheap: no network calls, no state mutation, no object allocation that could be cached, no `Future` creation (create futures in `initState`/state management, not in `FutureBuilder(future: fetch())`).
- Pass data through constructors or the project's state-management layer; widgets never reach into service locators directly unless that is the established pattern.
- Use `Key`s (`ValueKey(id)`) for items in reorderable/animated lists and when preserving state across rebuilds.

## Layout, theming and design tokens

- Colors, typography, spacing, radii and elevations come from `Theme.of(context)` (`ColorScheme`, `TextTheme`, `ThemeExtension`s for custom tokens). Never hard-code hex colors, font sizes or magic paddings in feature code.
- Support light and dark themes; use `ColorScheme.fromSeed` / Material 3 roles consistently.
- Responsive by default: `LayoutBuilder`, `MediaQuery.sizeOf(context)`, `Flexible`/`Expanded`, `Wrap`; breakpoints shared in one place. Test small phones, large phones, tablets and landscape. No overflow stripes.
- Respect safe areas (`SafeArea`, `MediaQuery.paddingOf`) and Android edge-to-edge.

## Navigation

- Use the router already in the project (go_router, auto_route, Navigator 2.0). Never mix routers.
- Routes and paths are constants; deep-link parameters are parsed and validated, never trusted.
- Guard authenticated routes centrally (redirects), not in each screen.

## Async, state and lifecycle

- After every `await`, check `if (!context.mounted) return;` (or `mounted` in `State`) before using `context` or calling `setState`.
- Dispose everything you create: `TextEditingController`, `ScrollController`, `AnimationController`, `FocusNode`, `StreamSubscription`, timers.
- Every async view renders loading, data, empty and error states; errors show a retry action and a human message, never a raw exception.
- Long or CPU-heavy work (JSON parsing of large payloads, image processing) goes to an isolate (`compute`/`Isolate.run`).

## Networking and data

- One HTTP client (dio/http) configured centrally with base URL, timeouts, auth interceptor and error mapping into domain errors.
- Models are immutable (`freezed`/`json_serializable` or hand-written `==`/`hashCode`/`copyWith`); parse at the boundary, never pass `Map<String, dynamic>` into UI.
- Tokens and secrets in `flutter_secure_storage`, never `SharedPreferences`. No API keys with write access in the app.

## Localization and accessibility

- User-facing strings through `AppLocalizations` (gen-l10n/ARB) if the project is localized; plurals and placeholders via ICU messages; dates/numbers via `intl`.
- Tap targets ≥ 48×48 dp; `Semantics`/`tooltip` labels for icon-only buttons; text scales with `MediaQuery.textScalerOf` without clipping; sufficient contrast from theme roles.

## Performance

- `ListView.builder`/`SliverList.builder`/`GridView.builder` for long or unbounded lists; `itemExtent`/`prototypeItem` when sizes are fixed.
- Scope rebuilds: listen to state in the smallest widget (`select`, `BlocSelector`, `Consumer`), use `RepaintBoundary` for independently animating areas.
- Avoid `Opacity`/`ClipRRect`/`saveLayer` over large subtrees in animations; prefer `FadeTransition`, `AnimatedOpacity`.
- Size images to display (`cacheWidth`/`cacheHeight`, `ResizeImage`); precache hero images.
- Profile in `--profile` mode with DevTools before optimizing.

## Errors and logging

- Install `FlutterError.onError` and `PlatformDispatcher.instance.onError` handlers that report to the crash reporter; never `print` in production code (use the project's logger; `avoid_print` lint).

## Testing

- Unit tests for logic (blocs/notifiers/repositories) with `flutter_test` + `mocktail`; widget tests for screens (pump, interact by `find.text`/`find.bySemanticsLabel`/`find.byKey`, assert visible outcomes); golden tests only where the project already uses them.
- Fake repositories and HTTP at the boundary; no real network in tests; `pumpAndSettle` only when animations end, otherwise `pump(duration)`.
- Run `flutter analyze` and `flutter test` before finishing; fix all analyzer warnings in changed files.

See `references/review-checklist.md` before finishing a change.
