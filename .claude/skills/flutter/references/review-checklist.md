# Flutter review checklist

Use before finishing a change or approving a merge request.

## Correctness

- [ ] `context.mounted` / `mounted` checked after every `await` before using `context` or `setState`.
- [ ] Controllers, focus nodes, animation controllers, subscriptions and timers disposed.
- [ ] No futures created inside `build` (e.g. `FutureBuilder(future: api.load())`).
- [ ] Loading, empty, error (with retry) and data states all handled.
- [ ] Null-safety: no `!` on values that can be null at runtime; no `late` fields read before assignment.
- [ ] Deep-link and route parameters validated.

## UI and design

- [ ] No hard-coded colors, font sizes, paddings or strings: theme tokens and localization used.
- [ ] Light and dark themes both look right.
- [ ] Works on small phones, large phones, tablets and landscape; no overflow stripes at large text scale.
- [ ] Safe areas and edge-to-edge respected.

## Accessibility

- [ ] Icon-only buttons have `tooltip`/`Semantics` labels; decorative images excluded from semantics.
- [ ] Tap targets at least 48×48 dp.
- [ ] Contrast meets WCAG AA in both themes.

## Performance

- [ ] `const` used where possible; state listened to in the smallest widget.
- [ ] Builders used for long lists; images sized for display.
- [ ] Heavy work off the UI isolate.

## Security and privacy

- [ ] Tokens in `flutter_secure_storage`; nothing sensitive in logs, analytics or `SharedPreferences`.
- [ ] New permissions justified, declared on both platforms, requested at runtime with rationale.

## Tests and tooling

- [ ] Unit/widget tests added or updated for new behaviour, including error paths.
- [ ] `flutter analyze` clean for changed files; `flutter test` passes.
- [ ] `pubspec.yaml` changes justified; `pubspec.lock` committed for apps.
