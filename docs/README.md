# Portal documentation

This repository owns the architecture and contracts shared by the portal's repositories.
Service repositories own their domain model, API, local commands and operational exceptions.

- [Architecture and decisions](architecture/README.md)
- [Application/platform contract v1](contracts/application-platform-v1.md)
- [Development standards](standards/development.md)
- [Build baseline and dependency updates](standards/build.md)
- [Runbooks](runbooks/README.md)
- [Shared product agents](agents.md)

Change a shared rule here and link it from consumers; do not copy it into service docs or agent instructions.
The contract version describes the interface, not deployment readiness. Breaking changes get a new contract version
and an explicit migration. Existing ADRs and archived OpenSpec changes remain historical records.
Component implementation and release documentation stays with its producer: `shared-java-libs`,
`shared-helm-charts`, `ui-widgets`, `internal-ci`, and `service-idp`.
