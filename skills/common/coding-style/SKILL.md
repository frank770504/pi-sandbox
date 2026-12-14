---
name: coding-style
description: >-
  Apply these coding and design conventions when creating, editing, refactoring,
  or reviewing source code. Follow the target repository's conventions and
  language idioms first. Do not load for documentation-only, explanation-only,
  or general administration tasks unless coding-style feedback is requested.
---

# Coding Style & Design Guidelines

Apply these guidelines in priority order: **existing repository conventions and toolchain > idiomatic conventions of the target language/version > the defaults below.**

## Structure & Flow

- **Match the host codebase first:** Follow existing naming, module structure, error-handling patterns, type discipline, and configured formatters/linters rather than introducing a competing style.
- **Keep changes simple and scoped:** Prefer the clearest direct solution for the task. Extract helpers when they separate top-level orchestration from distinct sub-tasks, isolate a cohesive responsibility, or eliminate real duplication—not prematurely for trivial one-off logic.
- **Prefer flat, readable control flow:** Use guard clauses and early returns to avoid deep nesting; keep functions focused and easy to scan.
- **Keep interfaces minimal and idioms native:** Keep single-use helpers private to the file/module and promote only genuinely reusable helpers to shared modules. Prefer standard-library facilities appropriate to the target language version (e.g., structured path APIs, built-in collection predicates/iterators).
- **Separate data from behavior:** Keep data structures focused on storage and lightweight accessors or predicates; place non-trivial calculations, transformations, and complex object construction in dedicated functions, modules, or behavioral components.
- **Prefer standard collection operations over manual loops:** Use standard-library collection algorithms, iterators, or built-in predicates supported by the target toolchain for straightforward single-pass queries and transformations; keep explicit loops for stateful, multi-step, or nested logic where they are genuinely clearer.
- **Choose accurate, distinct, domain-clear names:**
  - Match action verb specificity and weight to the actual work—prefer concrete verbs over vague catch-all prefixes, reserve computation-heavy verbs for genuine algorithmic work, and use lightweight retrieval verbs for simple lookups or snapshots.
  - Avoid overloaded domain terms: do not reuse a term that already implies one specific input, format, or mode when naming a broader, multi-mode concept.
  - Keep sibling identifiers visually and semantically distinct rather than differentiating related operations only by pluralization or a single character.
  - Use distinct terms for distinct hierarchy levels: avoid reusing the same noun for both a category or collection descriptor and an individual payload or element stored inside a parent structure.
  - Reserve execution-context suffixes for actual entry points or dispatchers: do not append thread or worker suffixes to synchronous helpers that merely require running in a specific execution context; document that precondition in a brief comment instead.
- **Make synchronization preconditions explicit in helper names:** When public operations acquire a lock and delegate to internal helpers that assume the caller already holds it, name those helpers unambiguously to indicate they do not acquire the lock rather than using ambiguous past-tense suffixes that can be misread as self-locking.

## Data, APIs & Boundaries

- **Model state honestly and explicitly:** Use the language's idiomatic types (booleans, enums/unions, `Option`/`Optional`/nullable references, `Result`/exceptions) rather than overloaded strings, magic values, or dummy placeholder objects that masquerade as valid data.
- **Avoid silent fallbacks and empty sentinel returns:** When a requested value, capability, or mode is unavailable, return an explicit absence or failure signal using the language's native constructs rather than silently substituting another mode or returning a dummy empty object; let callers handle missing cases explicitly.
- **Avoid duplicate state tracking:** Do not maintain a separate boolean flag or status field when presence, emptiness, or state in an existing container or nullable value already represents that condition.
- **Name non-obvious literals at the narrowest scope:** Replace unexplained magic numbers or literals with descriptive local variables or constants using the language's idiomatic naming. Promote them to module-level constants or configuration only when shared across multiple units or intentionally exposed as configurable parameters.
- **Prefer public APIs over private internals:** Use documented public interfaces of libraries, frameworks, and modules rather than relying on private fields, undocumented internals, or reflective workarounds. Only fall back to private internals when no public equivalent exists, and document why.
- **Validate real boundaries, not guaranteed invariants:** Validate external/untrusted inputs and genuine runtime failure modes at boundaries; avoid redundant checks already enforced by the compiler, type system, or framework.

## Fixes, Hygiene & Diagnostics

- **Fix root causes minimally without silent behavior changes:** Address the verified root cause directly rather than stacking speculative defensive layers (e.g., manual resource flushes, arbitrary caps, redundant restarts) unless empirically proven necessary. Never silently alter or degrade user-visible output, fidelity, or contracts without explicit approval.
- **Clean up after refactoring or removals:** Whenever simplifying or removing code, remove orphaned imports/dependencies, dead variables or helpers, and stale comments or documentation so everything stays accurate.
- **Maintain strict indentation consistency:** Never mix tabs and spaces for leading indentation; match the host repository's indentation character and style strictly across all lines, including wrapped signatures, expressions, and conditions.
- **Make errors and logs actionable:** Include enough operational context (component/operation, relevant identifier, and cause) to diagnose failures quickly, without exposing secrets or sensitive data.
