---
name: unit-testing
description: How to write fast, reliable unit and component tests in this project with its existing framework — what to test, structure and naming, test doubles, determinism, coverage of edge and failure paths, and fixing flaky tests. Use whenever adding or changing behaviour, fixing a bug, or reviewing tests.
metadata:
  version: '2.0.0'
  author: Smart Guide skill library
  smartguide-match-any: 'tests'
---

# Unit testing

Use the test framework, assertion style, folder layout and helpers the project already has (Jest/Vitest/Mocha, flutter_test, JUnit/Kotest, XCTest/Swift Testing, pytest, Go testing, RSpec). Read two existing tests near the code before writing a new one.

## What to test

- Every behaviour change ships with a test that fails without the change. Every bug fix starts with a failing regression test.
- Test public behaviour through the unit's public API: inputs → outputs, state changes, emitted events, calls to boundaries.
- Cover, for each behaviour:
  - the main success path with realistic data;
  - boundaries (empty, single, many; zero, negative, max; empty/unicode strings; first/last page);
  - failure paths (invalid input, dependency error, timeout, not found, permission denied, conflict);
  - async behaviour (ordering, cancellation, retries, debounce) with controlled time.
- Do not test framework code, third-party libraries, trivial getters/setters or private functions directly.

## Structure

- File and location mirror the source (`src/orders/service.ts` → `test/orders/service.test.ts` or a colocated `service.test.ts`, per the project).
- Names describe behaviour: `describe('OrderService.place')` + `it('rejects orders with no items')`; `test_place_order_rejects_empty_cart`; `func TestPlaceOrder_EmptyCart`.
- Arrange / Act / Assert, one behaviour per test. Parameterize repetitive cases (`it.each`, `@pytest.mark.parametrize`, table-driven tests, `@ParameterizedTest`).
- Builders/factories for test data with sensible defaults; override only what the test cares about.

## Test doubles

- Fake what you do not own or what is slow/non-deterministic: HTTP, databases, filesystem, clock, randomness, platform channels, message queues.
- Prefer in-memory fakes and stubs over mocks with call expectations; verify interactions only when the interaction is the behaviour (e.g. "sends one email").
- Never mock the unit under test or value objects; do not mock types you do not control deeply (wrap them in your own interface instead).
- Network in tests is mocked at the boundary (MSW/nock, `respx`, `httptest`, `URLProtocol`, `HttpTestingController`), never by patching globals in ad hoc ways.

## Determinism

- No real time: inject a clock or use fake timers (`vi.useFakeTimers`, `jest.useFakeTimers`, `fakeAsync`, `freezegun`, `TestCoroutineScheduler`).
- No sleeps; await the condition or advance fake time.
- Seed randomness; isolate state between tests (fresh fixtures, reset singletons, transactional DB tests); tests pass in any order and in parallel.
- No dependence on machine locale, timezone, network or files outside the test fixtures.

## Assertions

- Assert outcomes users or callers observe; specific matchers (`toEqual`, `toThrow(/message/)`, `assertThat(...).containsExactly`) over `toBeTruthy`.
- One logical assertion group per test; failure messages should tell what broke.
- UI/component tests query by role, label or visible text, not CSS classes or internal structure; snapshot tests only for small, stable output and reviewed like code.

## Coverage

- Aim for meaningful coverage of business logic and failure paths, not a number; do not write assertion-free tests to raise coverage.
- Keep the project's coverage thresholds passing.

## Flaky tests

- Reproduce by running the test repeatedly and in random order; look for shared state, real time, unawaited promises, network, ordering assumptions.
- Fix the cause. Never add retries, longer timeouts or `skip` to hide flakiness without an issue link and owner.

## Before finishing

- Run the changed test files, then the full unit suite with the project's command (see AGENTS.md); all green, no new warnings, no focused (`.only`/`fit`) or skipped tests left behind.
