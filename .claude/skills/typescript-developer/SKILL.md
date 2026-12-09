---
name: typescript-developer
description: Conventions for creating or changing TypeScript code in a target repository under workspace/ (Bun stack). Use before writing any TypeScript there - project setup, folder layout, naming, dependency injection, error handling, SOLID, tests in AAA format, Biome formatting/linting, and the checks to run before committing.
---

# TypeScript developer

Rules for TypeScript code in target repositories (`workspace/<repo>`). Git, branch and PR rules
are in `CLAUDE.md` and still apply. Reference example: `sh4r-common`, `src/clock/` and
`tests/clock/`.

## Stack and setup

Runtime, package manager and test runner: **Bun**. For a new repository:

- `package.json`:
  ```json
  {
    "name": "@whispergic/<repo>",
    "version": "0.0.0",
    "private": true,
    "type": "module",
    "main": "src/index.ts",
    "scripts": {
      "test": "bun test",
      "typecheck": "tsc --noEmit"
    }
  }
  ```
- Dev dependencies: `bun add -d typescript @types/bun`. Commit `bun.lock`.
- `.gitignore` contains `node_modules/`.
- `tsconfig.json`:
  ```json
  {
    "compilerOptions": {
      "target": "ESNext",
      "lib": ["ESNext"],
      "module": "Preserve",
      "moduleResolution": "bundler",
      "types": ["bun"],
      "strict": true,
      "noEmit": true,
      "skipLibCheck": true,
      "verbatimModuleSyntax": true
    },
    "include": ["src", "tests"]
  }
  ```

## Layout

- Code lives in a feature subfolder: `src/<feature>/`.
- **One entity per file** (one interface, class or function). The file is named exactly after
  the entity, in PascalCase: `IClock.ts`, `SystemClock.ts`, `FixedClock.ts`.
- `src/<feature>/index.ts` re-exports the feature. Use `export type { … }` for interfaces and
  types (required by `verbatimModuleSyntax`).
- `src/index.ts` re-exports features: `export * from "./<feature>";`.

```
src/
├── index.ts
└── clock/
    ├── IClock.ts
    ├── SystemClock.ts
    ├── FixedClock.ts
    └── index.ts
tests/
└── clock/
    ├── SystemClock.test.ts
    └── FixedClock.test.ts
```

## Design

### SOLID

- **S**: an entity has one reason to change. If it does two jobs, split it into two files.
- **O**: add behavior by adding a new implementation of an interface, not by adding
  `if`/`switch` on a type or flag to existing code.
- **L**: every implementation honors its interface's contract. A test double (`FixedClock`)
  behaves like the real one (`SystemClock`) within that contract.
- **I**: keep interfaces small and focused (`IClock` has one method). Don't make callers depend
  on methods they don't use.
- **D**: depend on interfaces, not concrete classes. Parameter and field types are interfaces.

### Dependency injection

- Dependencies come in through the **constructor**, or through an **explicit initializing
  function** for function-style modules (`createReport(deps: { clock: IClock })`).
- Inside business code: no `new` of collaborators, no globals, singletons or service locators,
  no module-level mutable state. Only the composition root (app entry point, test setup) creates
  concrete classes and wires them.
- Time goes through `IClock`. Never call `new Date()` or `Date.now()` directly in business code.

```ts
export class InvoiceService {
  constructor(private readonly clock: IClock) {}
}
```

### Errors: no swallowing

- No empty `catch`.
- No `catch` that only logs and continues.
- No returning `null`, `undefined` or a default value to hide a failure.
- Either handle the error in a meaningful way, or rethrow it. When adding context, wrap it:
  `throw new Error("Failed to load config", { cause: err });`.
- No silenced promises: no `.catch(() => {})`, no floating promises. `await` or return them.

### Naming and values

- Interfaces are prefixed with `I` (`IClock`).
- Implementations are named by behavior (`SystemClock`, `FixedClock`), not `ClockImpl`.
- A deterministic test double ships in `src/` next to the real implementation, so consumers can
  use it in their own tests.
- Return copies of mutable values (for example `Date`) so callers can't change internal state.

## Tests

- Location: `tests/<feature>/<Entity>.test.ts`, mirroring `src/`.
- Framework: `bun:test` (`describe`, `test`, `expect`).
- Import from the entity's own file (`../../src/clock/FixedClock`), not from an `index.ts`.
- Name tests after behavior: `now() returns the time given to the constructor`.
- **AAA format**: every test has `// Arrange`, `// Act`, `// Assert` sections. Act has exactly
  one action. If a test needs two actions, split it into two tests.

```ts
test("now() returns the time given to the constructor", () => {
  // Arrange
  const clock: IClock = new FixedClock(new Date(TIME));

  // Act
  const now = clock.now();

  // Assert
  expect(now.toISOString()).toBe(TIME);
});
```

## Formatting and linting (Biome)

- There is **one** Biome config: `biome.json` at the ai-factory root. It covers every repo in
  `workspace/`. Never add a `biome.json` or Biome dependency to a target repo.
- Run Biome from the ai-factory root (`bun install` there once):
  - `bun run fix workspace/<repo>`: format, apply safe lint fixes, organize imports.
  - `bun run check workspace/<repo>`: verify only, no changes.
  - `bun run format` / `bun run lint`: only one of the two. Without a path they cover all of
    `workspace/`.
- Biome enforces part of this skill: no empty blocks (`catch {}`), no useless `catch`, no
  floating promises, `import type` for types, interfaces named `I…`, PascalCase file names
  (`index.ts` allowed).
- Fix lint errors in the code. Don't disable rules with `biome-ignore` comments, and don't
  change `biome.json` as part of a target-repo task.

## Done when

All must pass before every commit:

```sh
# in workspace/<repo>
bun test
bun run typecheck
# in the ai-factory root
bun run check workspace/<repo>
```
