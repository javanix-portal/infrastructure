# ADR-0001: Shared portal standards and independent builds

Status: accepted, 2026-12-18.

## Context

Skills, Pinmap and RWX repeat platform contracts, review rules and some Gradle configuration.
Documentation copies have drifted in Maven URLs, chart versions and property prefixes. Shared runtime libraries,
Helm templates, widgets and reusable CI already have their own producer repositories. Spring Boot's BOM,
Dependabot and the existing project-library update mechanism already cover dependency management and updates.

## Decision

- Infrastructure owns shared architecture, versioned platform contracts and development standards under docs/.
- Services link to that baseline and document their parameters and exceptions. Domain architecture, APIs,
  migrations, resource measurements and service-specific runbooks remain in each service.
- Shared Java runtime code remains in shared-java-libs; Helm code in shared-helm-charts; UI code in ui-widgets;
  workflow and update tooling in internal-ci. No move back into infrastructure.
- Applications keep independent Gradle builds and local version catalogs. AOT/OpenAPI/test configuration stays local;
  no extra published Gradle convention, catalog artifact or release process is introduced.
- Spring Boot's BOM manages its dependency set; Dependabot handles external update proposals and the existing
  internal-ci fan-out handles project-library updates. Each repository verifies changes in its own CI.
- Maven IdP keeps its build tool and Boot parent. Its documented baseline is aligned without imposing client-app
  JPA/Modulith rules on the authorization server.

## Consequences

Common documentation has one owner while applications remain independently buildable.
Some build configuration remains repeated, matching the existing decision in infrastructure/TODO.md.
For the current small number of services, avoiding another artifact release/update chain is the simpler choice.
Reconsider shared build logic if recurring changes and actual drift make its maintenance cost worthwhile.
Historical ADRs remain historical records. Upgrade alignment and verification are documented in
[build standards](../../standards/build.md).
