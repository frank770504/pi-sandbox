---
name: jev-development
description: >-
  Use when the user explicitly asks for a Jev-assisted software-development plan,
  evaluation, or gate and the configured Jev MCP server is available.
---

# Jev-assisted development (opt-in)

This skill is manually invoked. It does not authorize or trigger Jev calls by itself.

- Follow the project's own instructions and obtain any required user approval before edits, tests, builds, or installations.
- Use only the configured Jev MCP tools; if they are unavailable, say so rather than inventing a score.
- Send TypeSafe only a minimized, non-sensitive task summary, constraints, generalized repository findings, and the plan. Never send source, diffs, paths, logs, credentials, customer data, or company-confidential details unless the user explicitly authorizes that specific disclosure and company policy permits it.
- Keep planning scores, deterministic test results, and any advisory gate result separate.
- Run deterministic tests before any gate. A gate is advisory and never overrides failing tests.
- Do not pass a diff to a gate unless the user authorizes the sharing and the diff contains only the approved task changes.
