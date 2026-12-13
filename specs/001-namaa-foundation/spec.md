# Feature Specification: Namaa Foundation

**Feature Branch**: `001-namaa-foundation`

**Created**: 2026-09-03

**Status**: Draft

**Input**: Establish the technical foundation for Namaa with Supabase cloud boundaries and without
implementing any product domain.

## Clarifications

### Session 2026-09-03

- Q: When the same record is changed locally and remotely, how should the Foundation handle it
  until a per-entity conflict policy is approved? → A: Use the newest timestamp as the active
  value and retain the non-winning version as a visible conflict record.
- Q: When the app’s stored data format changes, what must happen to a user’s existing local data?
  → A: Automatically migrate existing data and provide a recovery path if migration fails.
- Q: Which mobile and desktop operating systems must the first Foundation release verify as
  supported? → A: Android, iOS, Windows, macOS, and Linux.
- Q: Which cloud environment must the Foundation use before any production release? → A: Use the
  local Supabase stack for automated tests and an isolated non-production Supabase project for
  device integration.
- Q: How must locally persisted account data be protected when a device is lost or accessed by
  another person? → A: Encrypt all account data at rest and protect credentials with
  operating-system storage.

### Session 2026-09-04

- Decision: Supabase is the approved cloud integration. Automated cloud tests use the local
  Supabase stack, device integration uses an isolated non-production Supabase project, and
  Supabase account data uses Row Level Security with least-privilege access.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Use Namaa Through Connectivity Changes (Priority: P1)

As a Namaa user, I can open the application on a supported mobile or desktop device and keep using
the foundation-supported application state when connectivity is unavailable, so temporary network
loss does not stop the product from operating.

**Why this priority**: Local-first behavior and safe future synchronization are the base on which
every approved Namaa domain depends.

**Independent Test**: Start the foundation in offline mode, perform a foundation-supported local
state change, restart the application, and verify that the state remains available and is eligible
for later synchronization.

**Acceptance Scenarios**:

1. **Given** an initialized application with no network connection, **When** a supported local
   operation is performed, **Then** its result is persisted locally and presented without a remote
   response.
2. **Given** a locally persisted pending change, **When** connectivity returns, **Then** the
   application attempts synchronization without losing the local change.

---

### User Story 2 - Use Namaa in Arabic or English (Priority: P2)

As a Namaa user, I can use the application in Arabic or English, with Arabic content and layouts
displayed right-to-left, so the base experience is usable in both approved languages.

**Why this priority**: Arabic and English, including correct RTL behavior, are approved
product-wide requirements that later domains must inherit.

**Independent Test**: Launch the foundation in each supported locale, change the locale, and
inspect the application direction and localized foundation text.

**Acceptance Scenarios**:

1. **Given** the application starts in Arabic, **When** its root interface is displayed, **Then**
   its directionality is RTL and its foundation text is Arabic.
2. **Given** the application is running in either supported locale, **When** the user changes to
   the other supported locale, **Then** the root interface uses that locale and its proper text
   direction.

---

### User Story 3 - Receive a Consistent Foundation on Any Supported Target (Priority: P3)

As a Namaa user, I can launch the same product foundation on a supported mobile or desktop target
and use the app's one active theme, so platform adaptation does not change the product's data or
business semantics.

**Why this priority**: Namaa is one product across mobile and desktop, while presentation may
adapt to the platform.

**Independent Test**: Launch the foundation on one supported mobile target and one supported
desktop target and confirm that startup, navigation, and localized root presentation work on both
with the one active theme.

**Acceptance Scenarios**:

1. **Given** a supported mobile or desktop target, **When** the application launches, **Then** it
   reaches its registered root route without a platform-specific business-rule variant.
2. **Given** the application launches, **When** the root interface appears, **Then** it uses the one
   active theme with fixed colors (the default «نماء») whatever the device's light or dark
   appearance is, and a previously stored appearance value is ignored. *(Changed by owner decision
   on 2026-11-21; it replaced the light, dark, and system appearance selection.)*

### Edge Cases

- A remote service is unavailable, slow, or returns a failure: the application preserves locally
  persisted state, exposes a recoverable failure state, and does not block offline use.
- A pending local change is retried after restart or reconnection: the synchronization foundation
  does not create a second logical side effect.
- A requested locale preference cannot be restored: the application falls back to a supported
  locale without failing to launch. A stored appearance value from an earlier version is ignored
  and never prevents launch.
- A feature route is not registered or cannot be resolved: navigation reports a handled failure
  rather than exposing an unhandled error.
- A future platform requires an adapter that is unavailable: the foundation keeps business logic
  shared and reports the platform capability failure at the boundary.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The foundation MUST establish feature-first Clean Architecture boundaries with
  separate presentation, application/use-case, domain, and data concerns.
- **FR-002**: Domain logic MUST NOT directly depend on Flutter UI, Supabase, local database, route,
  notification, or other platform/infrastructure implementations.
- **FR-003**: Each future domain MUST own its canonical data and invariants; aggregating
  capabilities MUST consume domain-owned data and MUST NOT become a second source of truth.
- **FR-004**: Cross-domain communication MUST use explicit relationships, domain events, or
  application services and MUST NOT duplicate another domain's state.
- **FR-005**: The foundation MUST provide application-state representation through BLoC/Cubit
  boundaries without defining the behavior of any product domain.
- **FR-006**: The foundation MUST provide one application-wide dependency registration and
  resolution mechanism, with domain contracts resolved independently of concrete infrastructure.
- **FR-007**: The foundation MUST support reliable local persistence using the approved
  Drift/SQLite technology direction and provide a clear ownership boundary for persisted data and
  synchronization metadata.
- **FR-008**: A supported local operation MUST be able to apply locally, persist durably, update
  the visible state, and record any required remote synchronization without waiting for an active
  network connection.
- **FR-009**: The synchronization foundation MUST identify pending local changes, retry them after
  reconnect or restart, and make duplicate delivery or retry safe for future domain side effects.
- **FR-010**: When local and remote versions of the same synchronized record conflict, the
  foundation MUST use the newest timestamp as the active value and retain the non-winning version
  as a visible conflict record.
- **FR-011**: Supabase authentication and cloud infrastructure MUST be reachable only through
  infrastructure boundaries; Domain code MUST NOT depend directly on Supabase types or services.
- **FR-012**: The foundation MUST provide a registered application navigation root and an
  extensible route organization in which future features own their route entries without requiring
  product feature screens in this scope.
- **FR-013**: The foundation MUST support Arabic and English user-facing resources and apply RTL
  directionality correctly whenever Arabic is active.
- **FR-014**: The foundation MUST show one active theme with fixed colors, the default «نماء», and
  MUST NOT follow the device's light or dark appearance. A second theme (a season or a special
  day) MUST be addable as one more theme object, without changing any screen. *(Changed by owner
  decision on 2026-11-21; it replaced "support light, dark, and system appearance modes".)*
- **FR-015**: The foundation MUST support the same account-data and business-rule semantics on all
  supported mobile and desktop targets, while permitting adapters for target-specific capabilities.
- **FR-016**: The foundation MUST represent failures at appropriate boundaries so that UI can show
  a recoverable state without exposing infrastructure implementation details to Domain code.
- **FR-017**: The foundation MUST make unit, widget, and integration testing operational and MUST
  include enforceable coverage for architecture boundaries, persistence, offline/reconnect
  behavior, localization/RTL, routing, theme selection, and affected platform behavior.
- **FR-018**: Production adoption of the selected persistence, Supabase, synchronization,
  localization, and platform-support packages MUST wait for verification on Android, iOS, Windows,
  macOS, and Linux.
- **FR-019**: A persisted-schema change MUST automatically migrate existing local data. If
  migration fails, the application MUST preserve the prior local data and provide a recoverable
  failure path.
- **FR-020**: This foundation MUST NOT implement Tasks, authentication user flows, Finance, Quran,
  Prayer, or any other product-domain behavior.
- **FR-021**: Automated Supabase tests MUST use the local Supabase stack, and device integration
  before production release MUST use an isolated non-production Supabase project.
- **FR-022**: All account-scoped data persisted locally MUST be encrypted at rest, and credentials
  used to access protected data or cloud services MUST use operating-system protected storage.
- **FR-023**: The client MUST use only a Supabase publishable key; Supabase secret or service-role
  keys MUST NOT be embedded in a mobile or desktop application.
- **FR-024**: Every Supabase-exposed account-data operation MUST enforce account separation through
  Row Level Security and least-privilege grants.

### Foundation Acceptance Criteria

- **AC-001**: The application launches to its registered root route on Android, iOS, Windows,
  macOS, and Linux.
- **AC-002**: Automated boundary tests demonstrate that domain code has no direct dependency on
  Flutter UI, Supabase, or local persistence implementations.
- **AC-003**: An integration test can persist a foundation-owned record, restart the application,
  and retrieve the same record while offline.
- **AC-004**: An integration test can create a pending local change offline and observes one
  synchronization attempt after connectivity returns; a retry does not duplicate the change. A
  conflicting local and remote version selects the newest timestamp as active and retains the
  other version as a visible conflict record.
- **AC-005**: A boundary test demonstrates that Supabase access is replaceable by a test double
  without changing Domain code.
- **AC-006**: Automated tests verify dependency resolution for the application root and for a
  representative contract with a test implementation.
- **AC-007**: Automated tests verify registered-route navigation and handled unknown-route failure.
- **AC-008**: Widget tests verify Arabic and English resources, RTL in Arabic, and the one fixed
  theme (a stored appearance value does not change it).
- **AC-009**: The foundation test suite includes unit, widget, and integration test entry points
  and passes its defined checks without any product-domain implementation.
- **AC-010**: A migration test upgrades a persisted foundation record without data loss; an
  injected migration failure retains the prior record and exposes a recoverable failure state.
- **AC-011**: Automated Supabase tests run against the local Supabase stack rather than a
  production project, and a device integration test can use the isolated non-production Supabase
  project through the established infrastructure boundary.
- **AC-012**: A persistence-security test verifies that account-scoped local data is not readable
  from its persisted form without the application’s authorized protection context and that
  credentials are not stored in general application preferences.
- **AC-013**: A configuration-security test verifies that only a Supabase publishable key is
  present in the client configuration and that no secret or service-role key is embedded.
- **AC-014**: Local Supabase integration tests verify that an authenticated account cannot read or
  write another account's Foundation-owned rows through exposed data operations.

### Key Entities *(include if feature involves data)*

- **Local Record**: A foundation-owned representation of persisted application data with a clear
  owning boundary; it does not define a product-domain data model.
- **Pending Change**: A locally durable record that identifies a change awaiting remote
  synchronization and supports safe retry.
- **Synchronization Result**: The boundary outcome of a remote attempt, including success,
  recoverable failure, or a conflict record with its active version.
- **Application Preference**: A locally restorable foundation setting such as language.
- **Failure State**: A user-presentable, recoverable outcome translated from a boundary failure
  without leaking infrastructure details.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of Android, iOS, Windows, macOS, and Linux compatibility test runs complete a
  clean launch to the registered root route.
- **SC-002**: 100% of automated architecture-boundary checks pass with no direct Domain dependency
  on UI, cloud, or persistence implementations.
- **SC-003**: In 10 consecutive offline restart tests, locally committed foundation state remains
  available after each restart.
- **SC-004**: In 10 consecutive offline-to-online retry tests, each pending change produces no
  more than one logical remote effect; every injected version conflict selects the newest
  timestamp and retains the other version as a visible conflict record.
- **SC-005**: 100% of locale test cases render Arabic RTL and English LTR at the application root,
  both on the one fixed theme.
- **SC-006**: The foundation's unit, widget, and integration test suites pass before a later
  product-domain specification proceeds to implementation planning.
- **SC-007**: 100% of defined migration test cases either preserve the migrated local data or
  retain the prior data through the recovery path after an injected migration failure.
- **SC-008**: 100% of automated Supabase integration tests use the local Supabase stack rather
  than a production Supabase project.
- **SC-009**: 100% of defined account-data persistence tests confirm encrypted storage at rest and
  protected credential storage.
- **SC-010**: 100% of client configuration checks confirm that no Supabase secret or service-role
  key is shipped in mobile or desktop application artifacts.
- **SC-011**: 100% of defined account-isolation tests deny cross-account access through Supabase
  exposed data operations.

## Assumptions

- Foundation operations exist only to verify the platform, persistence, synchronization, routing,
  localization, theme, and error-handling capabilities; they do not create a product feature.
- The explicit Supabase decision and Constitution v2.0.1 supersede older cloud-provider wording in
  the project plan. The Foundation-selected package is production-locked after the completed
  five-target verification gate.
- The set of product domains and their detailed behavior remain out of scope for this
  specification and require their own approved specifications.
- Device-specific notification behavior is not implemented in this foundation; the foundation
  only preserves the architectural separation needed for future platform adapters.
