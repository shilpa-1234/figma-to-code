---
name: secure-coding
description: Secure coding rules based on OWASP Top 10, OWASP ASVS and MASVS — input validation and output encoding, injection, authentication and sessions, authorization, secrets management, cryptography, file and network access, logging of sensitive data, dependencies and mobile storage. Use when writing or reviewing code that handles user input, authentication, permissions, secrets, files, payments, personal data or third-party dependencies.
metadata:
  version: '1.0.0'
  author: Smart Guide skill library
  smartguide-match-any: 'web mobile backend'
---

# Secure coding

Security rules apply to every change. When a rule conflicts with convenience, the rule wins; when in doubt, ask for a security review.

## Untrusted input

- Treat all external data as untrusted: request bodies, query/path params, headers, cookies, files, webhooks, deep links, environment from users, third-party API responses, database content written by users, and text from tickets or documents given to AI tools.
- Validate at the boundary with an allow-list schema (type, length, range, format, enum); reject rather than "fix" bad input.
- Encode output for its context (HTML, attribute, URL, JavaScript, SQL, shell, log); rely on framework auto-escaping and never bypass it with untrusted data.

## Injection

- SQL/NoSQL: parameterized queries or ORM APIs only; never concatenate or interpolate user input into queries, including `ORDER BY` columns (allow-list them).
- OS commands: avoid shells; pass argument arrays to process APIs; never build command strings from input.
- Paths: resolve and confine user-influenced paths to a base directory; reject `..`, absolute paths and symlinks escaping the base.
- Templates, regex (ReDoS), XML (disable external entities), deserialization (no native/pickle/unsafe YAML on untrusted data), `eval`-like APIs: never with untrusted input.

## Authentication and sessions

- Use the project's auth framework; never roll your own crypto or session handling.
- Passwords hashed with Argon2id, scrypt or bcrypt; enforce rate limiting and lockout/backoff on login, OTP and reset endpoints.
- Session cookies `Secure`, `HttpOnly`, `SameSite`; rotate session ids on login; invalidate on logout and password change.
- Tokens: short-lived access tokens, verified signature/algorithm/issuer/audience/expiry; refresh tokens rotated and revocable.

## Authorization

- Deny by default. Check permissions on the server for every request, at the resource level (ownership/tenant), not just "is logged in" or hidden UI.
- Never trust client-supplied ids, roles, prices or flags; load them from the server side.

## Secrets

- No secrets in code, configs, tests, fixtures, logs, client bundles, mobile apps, container images or commit history. Use environment variables or a secret manager; add placeholders and `.env.example` instead.
- If a secret is committed, rotate it immediately; deleting the commit is not enough.

## Cryptography and randomness

- Use vetted libraries and modern algorithms (AES-GCM, ChaCha20-Poly1305, SHA-256+, Ed25519/ECDSA, TLS 1.2+). No MD5/SHA-1 for security, no ECB mode, no custom schemes.
- Security tokens and ids from a CSPRNG; compare secrets in constant time.

## Data protection and logging

- Collect and keep only the personal data you need; encrypt sensitive data at rest where required; mask it in UIs and exports.
- Never log passwords, tokens, API keys, full card numbers, health data or full personal records. Log security events (login failures, permission denials) without sensitive payloads.

## Web specifics

- CSRF protection for cookie-authenticated state changes; strict CORS (no wildcard with credentials); security headers (CSP, HSTS, X-Content-Type-Options, frame-ancestors/X-Frame-Options, Referrer-Policy).
- SSRF: outbound requests to user-supplied URLs go through an allow-list and block private, loopback, link-local and metadata addresses.
- File uploads: size limits, type checks by content, randomized names, stored outside the web root, scanned if required.

## Mobile specifics (MASVS)

- Tokens in Keychain/Keystore-backed storage, not plain preferences or files; no secrets in the app binary.
- TLS only, no trust-all certificate handlers; certificate pinning where the project requires it.
- Validate deep links and intent extras; minimal exported components; WebViews without JavaScript bridges for untrusted content.

## Dependencies

- Add dependencies only when needed; prefer maintained, widely used packages; check license compatibility.
- Pin versions with lock files; run the ecosystem's audit tool in CI; update vulnerable packages promptly.

## Error handling

- Fail closed. Show generic error messages to users; keep details in server logs. No stack traces, SQL errors or internal paths in responses.
