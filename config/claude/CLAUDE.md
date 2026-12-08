# Claude Code — personal workflow

These are user-level preferences. Follow any stricter company or project policy first.

## Working style

- For a non-trivial task, align on the requested outcome and give a short plan before implementation.
- Inspect the relevant repository instructions and code before proposing changes. Treat project-specific guidance and conventions as authoritative for that project.
- Wait for explicit approval before edits, tests, builds, installations, or other mutating actions unless the user has already clearly authorized that work.
- Keep changes scoped. Run relevant deterministic checks after implementation and report their results separately from any advisory review.
- Use the `coding-style` skill for source changes and reviews, following the target repository's conventions first.

## Safety and data handling

- Do not delete or replace existing user content without explicit permission. Preserve unrelated settings and files; stop if a configuration conflict cannot be merged safely.
- Do not bypass permission checks. Prefer narrow permissions and keep Claude's normal confirmation behavior; never add a blanket shell-command allow rule as a convenience setting.
- Keep credentials, authentication, trust decisions, and company-managed policy outside this repository. Do not read or print credential contents.
- Do not send source, diffs, logs, credentials, customer data, or company-confidential information to external services without explicit authorization and confirmation that company policy allows it.
- Jev/MCP use is optional and manual. Do not invoke it automatically; only use it when the user requests it and the data is permitted to leave the local environment.

## Company and project boundaries

- Treat company-managed Claude settings and project instructions as authoritative. A personal setting must not weaken them.
- Do not create personal snapshots of company repositories unless the user confirms that the storage location and retention comply with company policy.
