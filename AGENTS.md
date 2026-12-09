# ui-kit (`mbt-ui-kit`)

`opraying/ui-kit` (`native+js`, zero platform FFI) is headless behaviors, component specs, part recipes, and portable `@Ui.ViewNode` components. It depends on `opraying/ui`, `tailwind`, `fabric`, `reactive`, and `colors`.

## Layout

| Path | Role |
| --- | --- |
| `UiKitBehaviors/` | Headless interaction state machines |
| `UiKitSpec/` | `ComponentSpec`, slots, and `AgentBridge` |
| `UiKitRecipes/` | Design-system part recipes |
| `UiKit/` | Public entry and portable components |
| `UiKitCodegen/` | Recipe helpers |
| `examples/` | Smoke examples |
| `staging/` | Import snapshots, excluded from the build by `.moonignore` |
| `scripts/` | `ci.sh`, `check-fmt.sh`, `check-version.sh` |
| `README.md`, `CHANGELOG.md` | Introduction and release notes. Design notes are in `mbt-platforms/mbt-ui-kit/DESIGN.md` |

## Invariants

- **Zero platform FFI**: No `extern "C"` / `extern "js"` and no host SDK imports. Both targets must pass.
- **Recipes stay semantic**: Part classes come from `opraying/tailwind`. Do not hardcode RGB in recipes.
- **Single-process checking & loop bans**: `./scripts/ci.sh` runs one native test pass and one js test pass. Do not loop `moon check` per package and do not delete `_build` first.
- **No machine-local paths or credentials**: Resolve tools via `PATH` and `MOON_HOME`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Formatting | `./scripts/check-fmt.sh` | `moon fmt` on a dirty dependency tree |
| R2 | Version string | `./scripts/check-version.sh UiKit/lib.mbt` | editing only one of `moon.mod` and `UiKit` |
| R3 | Interfaces | `moon info` | hand-editing `pkg.generated.mbti` |
| R4 | Full CI gate (**once** at end) | `./scripts/ci.sh` | skipping either target |

## Guardrails

- **Write-if-changed**: Keep `moon info` and `moon fmt` idempotent.
- **Regression check**: After editing scripts or this file, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.
