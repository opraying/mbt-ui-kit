# ui-kit (`mbt-ui-kit`)

Zero-FFI headless behaviors, component specs, part recipes, and portable `@Ui.ViewNode` components (`native+js`).

## Layout

| Path | Role |
| --- | --- |
| `UiKitBehaviors/` | Headless interaction state machines |
| `UiKitSpec/` | `ComponentSpec`, slots, and `AgentBridge` |
| `UiKitRecipes/` | Design-system part recipes |
| `UiKit/` | Public entry and portable components |
| `UiKitCodegen/` | Recipe/codegen helpers |
| `examples/` | Smoke examples |
| `staging/` | Import snapshots, excluded from the build by `.moonignore` |
| `scripts/` | `ci.sh`, `check-fmt.sh`, `check-version.sh` |
| `README.md`, `moon.mod` | Introduction and module manifest. Design notes live in `/Users/kee/Workspace/mbt-platforms/mbt-ui-kit/DESIGN.md` |

## Invariants

- **Zero platform FFI**: No `extern "C"` / `extern "js"` and no host SDK imports. Both `native` and `js` must pass.
- **Recipes stay semantic**: Part classes come from `opraying/tailwind`. Do not hardcode RGB in recipes.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Formatting | `./scripts/check-fmt.sh` | `moon fmt` without the repo file list |
| R2 | Version string | `./scripts/check-version.sh UiKit/lib.mbt` | editing the version in only one of `moon.mod` and `UiKit` |
| R3 | Full CI gate (**once** at end) | `./scripts/ci.sh` | skipping either target |
