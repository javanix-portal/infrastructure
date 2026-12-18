# Build baseline and dependency updates

Each repository owns its build configuration and exact version pins. The Gradle applications use their own
backend/gradle/libs.versions.toml; shared-java-libs has a producer-local catalog; Maven service-idp uses pom.xml.
Keep patch versions in those executable files rather than duplicating them in service prose.

| Component | Baseline / source |
|---|---|
| Java toolchain/runtime | 25; each build, CI Java input and Docker runtime must agree |
| Spring Boot | Pinned in each Gradle app catalog and the IdP's Maven parent |
| Spring Modulith | Pinned in each client application's catalog |
| PostgreSQL | 17 |

Gradle applications use Kotlin DSL and their own wrapper, OpenAPI-first generated interfaces/client,
Spring AOT in bootJar and jlink on Alpine. Native images and the Java AOT cache are not used.
Build info receives appVersion/gitSha from internal-ci. The client apps remain modular monoliths with one backend
process/image/database each; their module lists/dependency graphs remain service-owned. Maven service-idp retains
its Boot parent and Java property; client-app JPA/Modulith rules do not apply to the authorization server.

## Ownership

Spring Boot's BOM manages the dependency versions it contains. Declare those dependencies without explicit versions;
do not duplicate their versions in another portal dependency platform. Dependencies/plugins outside the BOM retain
explicit pins in each repository. Dependabot proposes external dependency updates; the existing internal-ci release
fan-out proposes updates to project libraries. See [dependency updates](https://github.com/javanix-portal/internal-ci/blob/main/docs/dependencies.md).

AOT, OpenAPI generation, frontend embedding, test settings and the Java toolchain stay in each application's
build.gradle.kts. There is no separate published Gradle convention or shared catalog artifact. For the current small
set of applications, another release/publishing/update chain costs more than maintaining these local settings.
The shared runtime code/testkit, Helm templates and reusable CI remain in their existing producer repositories.
Common requirements belong in this documentation; application build files implement and verify them locally.

## Upgrade procedure

Review dependency update PRs and run each affected repository's tests and build. Library updates remain direct
version bumps through the existing fan-out; an intermediate build-configuration release is not required.
For a portal-wide Boot/JDK change, align app catalogs, shared-java-libs' test baseline, IdP's Boot parent/Java property,
wrappers where relevant, CI Java inputs and Docker build/jlink/runtime images. Image digests and jdeps --multi-release
must agree with the toolchain. Remeasure memory after Boot/JDK changes and run AOT image smoke checks.
Keep deployment-specific resources and JVM memory caps per service.
