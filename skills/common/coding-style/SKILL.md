---
name: coding-style
description: >-
  Apply these coding and design conventions when creating, editing, refactoring,
  or reviewing source code. Follow the target repository's conventions and
  language idioms first. Do not load for documentation-only, explanation-only,
  or general administration tasks unless coding-style feedback is requested.
---

# Coding Style & Design Guidelines

Apply these guidelines in priority order: **existing repository conventions and toolchain (naming, module structure, error-handling patterns, type discipline, configured formatters/linters) > idiomatic conventions of the target language/version > the defaults below.** Do not introduce a competing style.

## Structure & Flow

- **Keep changes simple and scoped:** Prefer the clearest direct solution for the task. Extract helpers when they separate top-level orchestration from distinct sub-tasks, isolate a cohesive responsibility, or eliminate real duplication of logic—not prematurely for trivial one-off logic, and not as a thin wrapper that only forwards to or renames an existing call. The test is whether the repeated code contains logic: when it is a few direct calls with nothing between them (no branching, computation, or error policy), keep it inline; once it contains such logic, extract a helper.
- **Prefer flat, readable control flow:** Use guard clauses and early returns to avoid deep nesting; keep functions focused and easy to scan. Do not carry a success or status flag through a sequence of fallible steps for later steps to re-check; return at the first failure.
- **Prefer deterministic mechanisms over probe-and-retry:** When a requirement can be met by construction (for example, a value that is unique by design), do that rather than checking external state for a conflict and retrying. The constructive version has no hidden I/O, no loop, and no race.
- **Release acquired resources on every exit path:** Once a resource is acquired (a device, file, lock, or connection), every later failure path must release it, and all paths must do so the same way. Prefer the language's scope-exit cleanup construct where one exists; otherwise, when adding an early return, check what is held at that point.
- **Make closure dependencies explicit:** Where the language lets a closure or anonymous function declare what it captures, list each captured variable instead of using a capture-everything default, so the declaration shows what it reads and what it may modify.
- **Keep interfaces minimal:** Keep single-use helpers private to the file/module. A shared module holds only code with at least two real callers and non-trivial shared logic; group shared items by what they are, and leave single-caller code with its caller.
- **Separate data from behavior:** Keep data structures focused on storage and lightweight accessors or predicates; place non-trivial calculations, transformations, and complex object construction in dedicated functions, modules, or behavioral components. Data with an invariant to protect is the exception: see "Encode invariants between values in types".
- **Prefer standard collection operations over manual loops:** Use standard-library collection algorithms, iterators, or built-in predicates supported by the target toolchain for straightforward single-pass queries and transformations; keep explicit loops for stateful, multi-step, or nested logic where they are genuinely clearer.
- **Choose accurate, distinct, domain-clear names:**
  - Match action verb specificity and weight to the actual work—prefer concrete verbs over vague catch-all prefixes, reserve computation-heavy verbs for genuine algorithmic work, and use lightweight retrieval verbs for simple lookups or snapshots.
  - Avoid overloaded domain terms: do not reuse a term that already implies one specific input, format, or mode when naming a broader, multi-mode concept.
  - Keep sibling identifiers visually and semantically distinct rather than differentiating related operations only by pluralization or a single character.
  - Use distinct terms for distinct hierarchy levels: avoid reusing the same noun for both a category or collection descriptor and an individual payload or element stored inside a parent structure.
  - Reserve execution-context suffixes for actual entry points or dispatchers: do not append thread or worker suffixes to synchronous helpers that merely require running in a specific execution context; document that precondition in a brief comment instead.
  - Name by content or behaviour, not by consumer or shape: a name should say what the thing holds or does. A name that only says who uses it, that it is shared, or what its structure looks like fails this, and so does a generic role noun. Test: if the name would fit an unrelated thing equally well, it is too vague.
  - Treat a conjunction in a function name as a sign of two jobs: split the function or keep the steps separate at the call site, rather than hiding a step the name does not mention.
  - Make the noun true of the value: the noun in a name must not claim something the value is not (a different kind, format, or unit). Name a member or variable by its role in the owner, not by restating its type, and do not repeat context the enclosing scope already gives.
  - Use the project's current vocabulary: search the codebase before naming a concept. When an older and a newer term coexist for the same concept, use the current one on every surface—identifiers, command-line options, configuration keys, and log messages. When renaming an existing option, configuration key, or other external interface, keep the old name working and have it emit a deprecation warning that names the replacement, or ask first.
  - Keep each namespace, module, or package level short and specific to what lives there; avoid nouns broad enough to hold anything.
- **Make synchronization preconditions explicit in helper names:** When public operations acquire a lock and delegate to internal helpers that assume the caller already holds it, name those helpers unambiguously to indicate they do not acquire the lock rather than using ambiguous past-tense suffixes that can be misread as self-locking.

## Data, APIs & Boundaries

- **Model state honestly and explicitly:** Use the language's idiomatic types (booleans, enums/unions, `Option`/`Optional`/nullable references, `Result`/exceptions) rather than overloaded strings, magic values, or dummy placeholder objects that masquerade as valid data. This applies to signatures too: a function that cannot fail must not return a success indicator, and call sites must not contain failure branches that can never run.
- **Avoid silent fallbacks and empty sentinel returns:** When a requested value, capability, or mode is unavailable, return an explicit absence or failure signal using the language's native constructs rather than silently substituting another mode or returning a dummy empty object; let callers handle missing cases explicitly.
- **Avoid duplicate state tracking:** Do not maintain a separate boolean flag or status field when presence, emptiness, or state in an existing container or nullable value already represents that condition.
- **Encode invariants between values in types:** When several values must stay consistent with each other (matching sizes, paired buffers), let one type own them and the operations that keep them consistent, and establish the invariant at construction, rather than passing loose pieces and re-checking them on every call. Use assertions for internal preconditions, which are programming errors, and keep runtime error paths for failures that can really happen.
- **Name non-obvious literals at the narrowest scope:** Replace unexplained magic numbers or literals with descriptive local variables or constants using the language's idiomatic naming. Promote them to module-level constants or configuration only when shared across multiple units or intentionally exposed as configurable parameters. When an expression combines several literals, name each one separately rather than folding them into one constant, so the names carry the explanation.
- **Prefer public APIs over private internals:** Use documented public interfaces of libraries, frameworks, and modules rather than relying on private fields, undocumented internals, or reflective workarounds. Only fall back to private internals when no public equivalent exists, and document why.
- **Validate real boundaries, not guaranteed invariants:** Validate external/untrusted inputs and genuine runtime failure modes at boundaries; avoid redundant checks already enforced by the compiler, type system, or framework.

## Fixes, Hygiene & Diagnostics

- **Fix root causes minimally without silent behavior changes:** Address the verified root cause directly rather than stacking speculative defensive layers (e.g., manual resource flushes, arbitrary caps, redundant restarts) unless empirically proven necessary. Never silently alter or degrade user-visible output, fidelity, or contracts without explicit approval.
- **Reuse before writing, and keep one library per kind of work:** Before adding a utility, check the repository and its existing dependencies for one. Where the codebase already uses a library for a kind of work, build on it rather than introducing a second way to do the same thing, including in new functions added to that codebase. Where nothing is established for that kind of work (a new repository, or a kind of work the codebase has not done yet), use the standard library of the target language version first, so code by different authors converges. Where the standard library has no facility for the work, add an established, maintained library through the project's dependency process (version pinning, approval) rather than writing your own. If a hand-written stopgap is unavoidable, isolate it in its own unit with a note naming the intended replacement.
- **Clean up after refactoring or removals:** Whenever simplifying or removing code, remove orphaned imports/dependencies, dead variables or helpers, and stale comments or documentation so everything stays accurate.
- **Maintain strict indentation consistency:** Never mix tabs and spaces for leading indentation; match the host repository's indentation character and style strictly across all lines, including wrapped signatures, expressions, and conditions.
- **Make errors and logs actionable:** Include enough operational context (component/operation, relevant identifier, and cause) to diagnose failures quickly, without exposing secrets or sensitive data.
