# Shared product agents

The portal's Claude Code roles live in [`.claude/agents`](../.claude/agents):
`architect`, `backend-dev`, `frontend-dev`, `code-reviewer`, `ui-designer`, `ux-reviewer`, `devops`.
Their prompts describe responsibilities. The target repository's `CLAUDE.md`, specs and review rules supply its stack and domain constraints.

## Use in a product repository

Check out `infrastructure` beside the target repository, then start Claude **from the target repository's root**:

```sh
claude --add-dir ../infrastructure
```

In an existing session, use `/add-dir ../infrastructure`, then check `/agents` for the shared roles.
Inside `infrastructure` itself, plain `claude` discovers the definitions directly.
This adds the infrastructure checkout to that session's working directories, so its files are accessible under the session's permissions.
It does not load infrastructure's `CLAUDE.md` by default; keep the target repository's context.

This setup is scoped to the product session. It needs no home-directory files, global settings, installation or per-project role copies.
A new product repository uses the same command; no central consumer registry needs updating.
Keep repository-specific instructions in its `CLAUDE.md` and linked documents.

Claude loads agents from flag-added directories through the `project` setting source, which must be enabled.
Restart the session after editing shared role definitions: additional directories do not live-reload agents.
A project `settings.json` entry for `permissions.additionalDirectories` alone does not provide equivalent agent discovery.
Directory symlinks are not supported for agent discovery.
See Claude's [additional-directory rules](https://code.claude.com/docs/en/permissions#additional-directories-grant-file-access-not-configuration)
and [subagent documentation](https://code.claude.com/docs/en/sub-agents).

## Edit and validate

Edit a role once in `infrastructure/.claude/agents/`, then validate its frontmatter from the infrastructure root:

```sh
claude plugin validate .claude/agents
```

This validates definitions without starting agents or installing a plugin. Check that each file also has a unique `name`
and a nonempty `description`. Code and UX reviewers report findings without editing files; implementation roles use the
existing user authorization and repository checks. Model and permission mode are inherited from the invoking session.
