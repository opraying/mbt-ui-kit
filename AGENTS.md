# ui-kit (`mbt-ui-kit`)

`opraying/ui-kit` (`0.7.25`, `native+js`, zero platform FFI) provides headless behaviors, component specs, the skin contract (`UiKitSkinCore` / `UiKitSkinBuiltin` / `UiKitSkinTesting`; no ambient theme globals), headless base primitives, and portable `UiKitComponents` / `UiKit` / `UiKitReactive` components. It depends on `opraying/colors@0.4.2`, `opraying/tailwind@0.5.11`, `opraying/fabric@0.5.23`, `opraying/reactive@0.1.6`, `opraying/ui@0.5.9`, and (for peripheral system/widget/canvas packages only) `opraying/ui-host@0.1.35`.

## Layout

| Path | Role |
| --- | --- |
| `UiKitBehaviors/` | Headless interaction state machines |
| `UiKitSpec/` | `ComponentSpec`, slots, and `AgentBridge` |
| `UiKitSkinCore/` | Skin contract, Default base part table (= required key list), `part_class`, palettes; no ambient theme |
| `UiKitSkinBuiltin/` | 8 builtin skins as lazy entries + Shadcn/8bit overlay deltas |
| `UiKitSkinTesting/` | `check_skin` admission checks |
| `UiKitAuthoring/` | `define_component` / `define_bag_component`, `KitEnv`, registry, static hosts, `bag_command` |
| `UiKitComponents/` | **The component facade (P3/P4b):** prefix-free thin functions for every catalog component + the catalog registry (`catalog_registry()`, `catalog_env(skin)`) |
| `UiKitBase/` | **Frozen** (maintenance only): headless primitives (`ui:*` tags, migrated from retired `holt/ui/base`) |
| `UiKit/` | **Frozen** stateless `@Ui.ViewNode` renderers — the internal implementation behind the catalog entries; not a component API for new code |
| `UiKitReactive/` | `@Reactive.Signal` composites (pickers, inspectors, terminal, …); its legacy duplicates of catalog components are on the single-definition ratchet |
| `UiKitCodegen/` | Recipe helpers |
| `examples/` | Smoke examples |
| `scripts/` | `ci.sh`, `check-fmt.sh`, `check-version.sh` |
| `README.md`, `CHANGELOG.md` | Introduction and release notes. Design notes are in `mbt-platforms/mbt-ui-kit/DESIGN.md` |

## Invariants

- **Zero platform FFI & clean dependencies**: No `extern "C"` / `extern "js"`, no host SDK imports, and zero dependency on `opraying/ui-native` or `holt`. Core packages (`UiKitBehaviors`, `UiKitSpec`, `UiKitSkinCore`, `UiKitSkinBuiltin`, `UiKitAuthoring`, `UiKitComponents`, `UiKitBase`, `UiKit`, `UiKitReactive`) also stay strictly zero-`ui-host` (enforced by `scripts/check-core-imports.sh`), while peripheral packages (`UiKitSystem`, `UiKitMacos`..`UiKitWeb`, `UiKitWidgets`, `UiKitChart`, `UiKitIcons`, `UiKitRichtext`) may import `opraying/ui-host/{UiHostCore,UiCanvas}`. Both targets (`native` and `js`) must pass.
- **Recipes & tokens stay semantic**: Part classes come from `opraying/tailwind@0.5.9` with semantic tokens (`text-foreground`, `bg-card`, `border-border`, `bg-primary`, `text-muted-foreground`) and valid `px` units (`[12px]`). Do not hardcode RGB in recipes or default-palette components.
- **Token-driven Signature Style physics**: `UiKitSkinCore/base_parts.mbt` `btn_common` must never hardcode `active:scale-*` or `transition-all`; keep lift/press physics driven by tokens in `UiKit/lib.mbt`.
- **Single-process checking & loop bans**: `./scripts/ci.sh` runs one native test pass and one js test pass. Do not loop `moon check` per package and do not delete `_build` first.
- **No machine-local paths or credentials**: Resolve tools via `PATH` and `MOON_HOME`.

- **One definition per component (P3 gate)**: a component is defined once, with `define_component` / `define_bag_component`, and exposed once, as a prefix-free thin function in `UiKitComponents`. `./scripts/check-single-definition.sh` fails on a new same-named public function in another kernel package, on any new `kit_`-prefixed component function, and on any new public function in the frozen `UiKit` / `UiKitBase`. Pre-existing duplicates live on `scripts/single-definition/legacy-duplicates.txt` (a ratchet: it only shrinks; the gate fails on stale entries). Frozen lists: `scripts/single-definition/frozen-*.txt`.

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

## Workspace, Temp Artifacts & Release

- **Shared external workspace (`mbt-workspace`)**: Develop, check, and test this repo as a member of the shared external workspace (`source "$HOME/.cache/mbt/workspaces/core/env.sh"`, initialized via `mbt-workspace ws init`) so all 32 `opraying/*` modules and consumers share one external `_build/` + `ccache`. Do not create or commit in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene` enforces zero in-repo build artifacts); committed `moon.mod` keeps registry version pins only (never `path =` or machine-local paths).
- **Project-local temp & verification artifacts (`scratchpad/`)**: Place all agent-generated temporary files, verification logs, screenshots, recordings, and one-off scripts inside this repo's gitignored & `.moonignore`d `scratchpad/` directory — **never** write to `/tmp`, `$TMPDIR`, or `$HOME`. Never import from or commit `scratchpad/`.
- **Zero-bump daily dev & milestone releases**: Do **not** manually bump `version` in `moon.mod`, edit `pub fn version()`, tag `v*`, or run `moon publish` after edits. Use Conventional Commits (`feat:`, `fix:`, `feat!:` / `BREAKING CHANGE:` for public API removals or signature changes, `docs:`/`test:`/`chore:` for non-release commits) and keep `pkg.generated.mbti` synced (`moon info`). Versioning (`0.x`: breaking → minor, feat/fix → patch), `CHANGELOG.md`, downstream `moon work sync` pins, isolated `MOON_WORK=off` registry gate + `ci package-audit`, consumer acceptance (`holt`, `verx-studio`, `design-studio`), and publishing are automated at milestones via `mbt-workspace` (`milestone plan` → `milestone run` → `milestone remote`; see `mbt-workspace/RELEASE_FLOW.md`).
