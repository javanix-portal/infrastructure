# Development standards

Shared rules for the Gradle client applications Skills, Pinmap and RWX. IdP-specific JDBC/server architecture
is outside the JPA/Modulith rules. Local exceptions and domain rules belong in each service's REVIEW_LESSONS.

## Use existing facilities

Check Spring, JDK, generated contracts and the portal libraries before writing helpers. Prefer derived queries,
JPQL, `@Lock`, `@Modifying`, Bean Validation, ProblemDetail, configuration properties, RestClient,
application events and injected Clock. Use TanStack Query for frontend server-state caching/invalidation/retry.
Prefer declarative constraints and configuration to duplicate validation/parsing logic.
No native SQL or hand-written JDBC in application main code where JPA works. Tests use repositories except
schema-constraint assertions and documented large-fixture exceptions.

## Structure

Modules expose root-package APIs and events; repositories/entities stay private. Verify Spring Modulith boundaries.
Common code depends on no feature module. Shared generic errors/security belong in portal libraries; domain-specific
errors remain in the app. No interface with a single implementation, except generated mappers, repositories,
HTTP clients and intentional platform SPIs. Avoid one-use wrapper classes, duplicated constants and speculative switches.
Merge duplicate flows, delete redundant code/tests/spec lines. Comments explain reasons, not the code itself.
Use constructor injection, injected Clock and structured logging; no standard streams.

## Identity, data and UI

Every user-owned resource must be scoped through its owner, directly or through an owned aggregate.
Foreign resources return 404; each feature has a two-user isolation test. Do not prescribe a user_id column
on every child table when aggregate ownership and database constraints already enforce it.
Server errors carry stable codes translated by the client. Never translate user-entered content.
Bound public/unbounded input. Never log or return secrets, tokens, provider keys or user queries.
Auth/session/security customizations use shared-library properties/SPIs, not copied configurations.

## Tests and enforcement

Use real PostgreSQL in Testcontainers, no mocked database. The shared testkit provides the OIDC stub and API helpers;
WireMock is for external HTTP. Test behaviour once; parameterize equivalent domain cases rather than cloning tests.
Prefer an API/user-flow test for observable behaviour; keep focused unit tests for nontrivial domain algorithms,
boundaries and failure cases. Do not test accessors, framework behaviour or literal CSS/source text as a substitute
for runtime verification. Check shared-library behaviour in its producer; consumers keep wiring/override and domain
coverage instead of copying the producer's protocol matrix. A deletion should name the surviving coverage or explain
why the asserted detail is not a requirement. Keep the shared Spring test context reusable. Common ArchUnit rules are PortalArchitectureRules from
com.javanix.portal:testkit; apps supply package scopes and local rules. Frozen baselines only shrink.
A rule needing an exception must be discussed and recorded, never silently bypassed.
Common chart/image checks live in internal-ci. Performance/load measurement belongs to the portal;
service-specific bounded-memory tests remain in the service.

Before reporting work complete, identify existing facilities consulted, any new one-use abstractions and what
became redundant. Add general review lessons here and machine-checkable rules in the producer's testkit;
keep only local lessons in services. Version/build policy: [build.md](build.md).

## Specification workflow

Current capability requirements live in docs/openspec/specs/<capability>/spec.md. Behavioural changes start with a proposal,
optional design, tasks and ADDED/MODIFIED/REMOVED requirement deltas under docs/openspec/changes/<id>.
Requirements use SHALL and WHEN/THEN scenarios. Update OpenAPI before generated server/client code.
After implementation/review, fold implemented deltas into current specs; archive a change only when its completion criteria hold.
Archived change documents and superseded ADRs record history; they are not current setup/version/operations instructions.
Keep roadmap focused on future scope/order, TODO on outstanding work and measurements in their dedicated documents.
