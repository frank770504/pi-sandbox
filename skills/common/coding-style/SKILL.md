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

## Core Principles

- **Match the host codebase first:** Follow existing naming, module structure, error-handling patterns, type discipline, and configured formatters/linters rather than introducing a competing style.
- **Keep changes simple and scoped:** Prefer the clearest direct solution for the task. Extract helpers when they isolate a cohesive responsibility or eliminate real duplication, not prematurely for one-off logic.
- **Prefer flat, readable control flow:** Use guard clauses and early returns to avoid deep nesting; keep functions focused and easy to scan.
- **Model state honestly and explicitly:** Use the language's idiomatic types (booleans, enums/unions, `Option`/`Optional`/nullable references, `Result`/exceptions) rather than overloaded strings, magic values, or dummy placeholder objects that masquerade as valid data.
- **Validate real boundaries, not guaranteed invariants:** Validate external/untrusted inputs and genuine runtime failure modes at boundaries; avoid redundant checks already enforced by the compiler, type system, or framework.
- **Keep interfaces minimal and idioms native:** Keep internal helpers private to the file/module unless broader reuse is needed, and prefer standard-library facilities appropriate to the target language version (e.g., structured path APIs, built-in collection predicates/iterators).
- **Make errors and logs actionable:** Include enough operational context (component/operation, relevant identifier, and cause) to diagnose failures quickly, without exposing secrets or sensitive data.
