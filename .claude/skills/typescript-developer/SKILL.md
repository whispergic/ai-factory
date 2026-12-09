---
name: typescript-developer
description: Conventions for creating or changing TypeScript code in a target repository under workspace/ (Bun stack). Use before writing any TypeScript there - project setup, dependencies between repos, folder layout, naming, classes and dependency injection, minimal entities, error handling, SOLID, tests in AAA format, Biome formatting/linting, and the self-review and checks to run before committing.
---

# TypeScript developer

Rules for TypeScript code in target repositories (`workspace/<repo>`). Git, branch and PR rules
are in `CLAUDE.md` and still apply. Reference examples: `sh4r-common` (`src/clock/`,
`src/logging/` and their tests), `sh4r-channel` (`BiChannel`: abstract base class).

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
- Before you build on a new external or native dependency, spike it in the scratchpad first:
  install it and check in a few lines that it loads and works in Bun. If it doesn't, stop and
  report before you write code around it.

## Dependencies between repos

- There is no package registry. Another workspace repo is a `file:` dependency:
  `"@whispergic/<repo>": "file:../<repo>"`. Bun copies it into `node_modules`, so run
  `bun install` again after changing that repo.
- Direction: `sh4r-common` depends on no other repo. Generic, reusable pieces (clock, logger,
  serializers) go into `sh4r-common`. A type that belongs to one domain (for example `Envelope` in
  `sh4r-channel`) stays in that domain's repo, and `sh4r-common` must not import it.
- One change across repos = one branch and one PR per repo, in dependency order
  (`sh4r-common` first).

## Layout

- Code lives in a feature subfolder: `src/<feature>/`.
- **One entity per file** (one interface, class or type). The file is named exactly after
  the entity, in PascalCase: `IClock.ts`, `SystemClock.ts`, `FixedClock.ts`. Biome rejects
  camelCase file names such as `createThing.ts`.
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

### Classes

- Implementations are **classes**: dependencies come in through the constructor, and state lives
  in `#private` fields.
- Shared behavior goes in an **abstract base class**. Subclasses override only small
  `protected abstract` methods. Example: `BiChannel` does framing and serialization, and
  `IrohChannel` implements only `writeBytes()`, `readBytes()` and `close()`.
- Asynchronous construction: a `private constructor` plus `static async create(…)`. Example:
  `IrohChannelFactory.create(serializer, relayMode)`.
- Don't use functions that return object literals full of closures, nested closures with mutable
  state, or `type X = ReturnType<…>` inside functions.

```ts
export class InvoiceService {
  readonly #clock: IClock;

  constructor(clock: IClock) {
    this.#clock = clock;
  }
}
```

### Keep it minimal

- Create only the entities the task needs. Don't add extra interfaces, adapters, helper types
  or test doubles "for later" or "to make testing easier". If you think one is needed, propose
  it and let the owner decide.
- Use a library's own types instead of wrapping them. Example: iroh's `RelayMode`, not your own
  relay-option type.
- A deterministic test double ships in `src/` (like `FixedClock`, `MemoryLogger`) only when
  consumers need it in their own tests. To test an abstract base class, define a small subclass
  inside the test file.

### Clean code

- No `as` casts. Narrow with `typeof`, `in` and early returns, so TypeScript can infer the type.
- Prefer platform APIs to hand-written helpers (for example `Uint8Array.prototype.toBase64()` and
  `Uint8Array.fromBase64()`).
- Short methods, no deep nesting, no duplicated error messages. Give a repeated check its own
  private method.

### Portable contracts

Interfaces meant to work across runtimes (Bun, Node, Deno, WASM) and to be ported to Rust or Go:

- Use only `Uint8Array`, `string`, `number`, `boolean` and `Promise`. No Node `Buffer`, no Node
  streams.
- "No more data" is `undefined` (Rust `Option::None`, Go `io.EOF`). Errors are rejected promises.
- Document any wire format (byte layout, limits, an example) in the repo's README.

### SOLID

- **S**: an entity has one reason to change. If it does two jobs, split it into two files.
- **O**: add behavior by adding a new implementation of an interface or a subclass, not by adding
  `if`/`switch` on a type or flag to existing code.
- **L**: every implementation honors its interface's contract. A test double (`FixedClock`)
  behaves like the real one (`SystemClock`) within that contract.
- **I**: keep interfaces small and focused (`IClock` has one method). Don't make callers depend
  on methods they don't use.
- **D**: depend on interfaces, not concrete classes. Parameter and field types are interfaces.

### Dependency injection

- Dependencies come in through the **constructor** (or `static create(…)` when it's async).
- Inside business code: no `new` of collaborators, no globals, singletons or service locators,
  no module-level mutable state. Only the composition root (app entry point, test setup) creates
  concrete classes and wires them.
- Time goes through `IClock`. Never call `new Date()` or `Date.now()` directly in business code.

### Errors: no swallowing

- No empty `catch`.
- No `catch` that only logs and continues.
- No returning `null`, `undefined` or a default value to hide a failure.
- Either handle the error in a meaningful way, or rethrow it. When adding context, wrap it:
  `throw new Error("Failed to load config", { cause: err });`.
- Let errors from the platform propagate (`JSON.parse` throws `SyntaxError`). Don't wrap each
  call just to rename the error.
- No silenced promises: no `.catch(() => {})`, no floating promises. `await` or return them.

### Naming and values

- Interfaces are prefixed with `I` (`IClock`).
- Implementations are named by behavior (`SystemClock`, `FixedClock`), not `ClockImpl`.
- Return copies of mutable values (for example `Date`) so callers can't change internal state.

## Tests

- Location: **every** test, unit and integration, lives in `tests/<feature>/<Entity>.test.ts`,
  mirroring `src/`. Never put tests in `src/`.
- Framework: `bun:test` (`describe`, `test`, `expect`).
- Import from the entity's own file (`../../src/clock/FixedClock`), not from an `index.ts`.
  Other workspace repos are imported by package name.
- `describe` is named after the entity (`describe("FixedClock", …)`).
- Name tests after behavior, starting with the method: `now() returns the time given to the
  constructor`, `read() returns undefined after the peer closes`.
- Declare the subject through its interface: `const clock: IClock = new FixedClock(…)`.
- **AAA format**: every test has the markers `// Arrange`, `// Act`, `// Assert`, exactly as
  written. Put any explanation on its own comment line.
- **Act has exactly one action.** No loops, no `Promise.all`, no "read everything" helper. If
  something must run while the action happens, start it in Arrange (`const sending =
  channel.send(big);`) and await it in Assert.
- **One behavior per test.** If the name needs "and", split it into two tests. To test an order,
  read the first item in Arrange and check that the one action returns the second.
- Helpers in a test file only build inputs or arrange state (for example `frame(payload)` or
  `openChannels()`).
- Integration tests use the real setup (real endpoints, real network). Slow tests: call
  `setDefaultTimeout(…)` once at the top of the file instead of passing a timeout to each test.
  Say in a comment when a test needs the internet. Release resources in `afterEach`.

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
- Biome also formats Markdown. A code block tagged `json` gets reformatted, so tag exact wire
  examples as `text`.
- Biome enforces part of this skill: no empty blocks (`catch {}`), no useless `catch`, no
  floating promises, `import type` for types, interfaces named `I…`, PascalCase file names
  (`index.ts` allowed).
- Fix lint errors in the code. Don't disable rules with `biome-ignore` comments, and don't
  change `biome.json` as part of a target-repo task.

## Done when

1. All checks pass:
   ```sh
   # in workspace/<repo>
   bun test
   bun run typecheck
   # in the ai-factory root
   bun run check workspace/<repo>
   ```
2. **Self-review.** Green tests and a clean Biome run don't prove the code follows this skill.
   Before you report, read the diff against this file and the reference examples:
   - classes, no closure-heavy code
   - only the entities the task needs
   - no `as` casts
   - every test in `tests/`
   - one action in each Act
   - one behavior per test
   - test names start with `method()`
