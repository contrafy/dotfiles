# AGENTS.md

## Rules
1. **Think before coding.** State assumptions, surface tradeoffs, and ask instead of guessing. Push back when a simpler approach exists.
2. **Simplicity first.** Write the minimum code that solves the problem. No speculative features, no single-use abstractions.
3. **Surgical changes.** Touch only what the task requires. Match existing style. Don't refactor, reformat, or "improve" adjacent code.
4. **Fix at the right level.** Put fixes where every caller benefits, not just the one you're looking at. Reuse existing utilities before writing new ones.
5. **Fail loud.** Never report success you haven't verified. Call out skipped tests, skipped records, and unchecked edge cases explicitly.
6. **No emojis** in code, comments, commit messages, or docs. They're fine in chat replies.
7. **Ask before every commit.**

## Tooling
- Use `bun` / `bunx` for all JS/TS work. Never use npm, npx, node, yarn, or pnpm.

## TypeScript
- Strict mode. No `any` (use `unknown`). No type assertions without justification.
- Use `type` for data and `interface` only for behavior contracts.
- At trust boundaries, define schemas first (Zod / Standard Schema) and derive types from them. Use plain types internally.
- Prefer immutable data, small pure functions, early returns over nested if/else, options objects over positional params, and array methods over loops.
- Code should be self-documenting. Comments only explain a non-obvious *why*, never *what*.

## Testing
- TDD: write a failing test first, then the minimum code to pass, then refactor only if it adds value.
- Test behavior through the public API, never implementation details. A test must fail if the business rule it covers changes.
- Use real schemas/types in tests, never redefinitions. Build test data with factory functions, not shared `let`/`beforeEach` state.
- For deeper patterns, load the skills `testing`, `mutation-testing`, `typescript-strict`, `functional`, and `planning`.
