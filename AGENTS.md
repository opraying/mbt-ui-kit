# ui-kit (`mbt-ui-kit`)

`opraying/ui-kit` (`0.7.33`, `native+js`, zero platform FFI) provides headless behaviors, 80 component specs, the skin contract (`UiKitSkinCore` / `UiKitSkinBuiltin` / `UiKitSkinTesting`; no ambient theme globals), `UiKitAuthoring`, Styled-only `UiKitComponents` (79 prefix-free facades, universal `Bind[T]` + `initial~` + `testid~`, 0 duplicates), and independent portable OS-native controls (`UiKitSystem` + 7 `UiKit<Os>` packages). Core kernel packages (8) stay strictly zero-`ui-core`/`ui-host`; peripheral packages (9) may import `opraying/ui-core` protocol only (zero `ui-host` / OS FFI).

## Layout

| Path | Role |
| --- | --- |
| `UiKitBehaviors/` | Headless interaction state machines |
| `UiKitSpec/` | `ComponentSpec`, slots, and `AgentBridge` |
| `UiKitSkinCore/` | Skin contract, Default base part table (= required key list), `part_class`, palettes; no ambient theme |
| `UiKitSkinBuiltin/` | 8 builtin skins as lazy entries + Shadcn/8bit overlay deltas |
| `UiKitSkinTesting/` | `check_skin` admission checks |
| `UiKitAuthoring/` | `define_component` / `define_bag_component`, `KitEnv`, registry, static hosts, `bag_command`, internal `comp_*` primitives |
| `UiKitComponents/` | **Styled-only component facade (v12):** 80 prefix-free thin functions over 81 specs (`Bind[T]` + `initial~` + `testid~`, 0 duplicates), catalog registry (`catalog_registry()`, `catalog_env(skin)`), and host-free shell layouts (`title_bar`, `split_view`, `dock_area`, `sidebar_shell`, `stat_card`, `lazy_grid`, `lazy_list`, `reorderable_list`) |
| `UiKitCodegen/` | Recipe & native-control codegen helpers |
| `UiKitIcons/` | Peripheral (`ui-core` only): `icon_view`, `icon_by_name`, `drawing_batch_canvas` |
| `UiKitSystem/` | Peripheral (`ui-core` only): independent portable OS-native controls (zero layout primitives, zero `switch_toggle`/`popup_select` aliases, single-channel `Unit` callbacks + `Bind[T]` + `size?` + `testid?`) |
| `UiKit{Macos,Ios,Android,Linux,Windows,Watch,Web}/` | Peripheral (`ui-core` only): platform-specific controls, `is_available()`, and typed platform prop structs (`macos={...}`, `ios={...}`, etc.) |
| `examples/` | Smoke examples (`basic`) and the third-party kit example `custom_kit/acme` (`acme:Rating` on the public authoring API) |
| `examples/playground/` | Separate dev-only module `opraying/ui-kit-playground` (never published, workspace member via `--extra-member`): `App` (`native+js`) + `cmd/Macos` window on `ui-native` |
| `scripts/` | `ci.sh`, `check-fmt.sh`, `check-version.sh`, `check-core-imports.sh`, `check-single-definition.sh`, `check-facade-props.sh` |
| `README.md`, `CHANGELOG.md` | Introduction and release notes. Design notes are in `mbt-platforms/mbt-ui-kit/DESIGN.md` |

## Invariants

- **Zero platform FFI & clean dependencies**: No `extern "C"` / `extern "js"`, no host SDK imports, and zero dependency on `opraying/ui-native` or `holt`. The 8 core kernel packages (`UiKitBehaviors`, `UiKitSpec`, `UiKitSkinCore`, `UiKitSkinBuiltin`, `UiKitSkinTesting`, `UiKitAuthoring`, `UiKitComponents`, `UiKitCodegen`) stay strictly zero-`ui-core`/`ui-host` (enforced by `scripts/check-core-imports.sh`), while the 9 peripheral packages (`UiKitIcons`, `UiKitSystem`, `UiKitMacos`..`UiKitWeb`) may import `opraying/ui-core` protocol packages only. Both targets (`native` and `js`) must pass.
- **Independent Styled vs Native modules (v12)**: `UiKitComponents` is Styled-only (no `Realization::System` or `BindingPolicy` switching), `UiKitSystem` holds standalone portable OS-native controls (no layout primitives, single-channel `Unit` callbacks + `Bind[T]`), and `UiKit<Os>` holds platform-specific controls/props. Legacy packages `UiKit`, `UiKitBase`, `UiKitRecipes`, `UiKitReactive`, and `UiKitWidgets` are retired and deleted.
- **Recipes & tokens stay semantic**: Part classes come from `opraying/tailwind@0.5.9` with semantic tokens (`text-foreground`, `bg-card`, `border-border`, `bg-primary`, `text-muted-foreground`) and valid `px` units (`[12px]`). Do not hardcode RGB in recipes or default-palette components.
- **Token-driven Signature Style physics**: `UiKitSkinCore/base_parts.mbt` `btn_common` must never hardcode `active:scale-*` or `transition-all`; keep lift/press physics driven by tokens in `UiKitComponents/primitives.mbt` / `UiKitAuthoring/button.mbt`.
- **Single-process checking & loop bans**: `./scripts/ci.sh` runs one native test pass and one js test pass. Do not loop `moon check` per package and do not delete `_build` first.
- **No machine-local paths or credentials**: Resolve tools via `PATH` and `MOON_HOME`.

- **One definition per component (P3 gate)**: a component is defined once, with `define_component` / `define_bag_component`, and exposed once, as a prefix-free thin function in `UiKitComponents`. `./scripts/check-single-definition.sh` fails on a new same-named public function in another kernel package, on any new `kit_`-prefixed component function. Pre-existing duplicates live on `scripts/single-definition/legacy-duplicates.txt` (a ratchet: it only shrinks; the gate fails on stale entries).
- **Facade props match the specs (P4 gate)**: every labelled parameter of a `UiKitComponents` facade function is a `PropSpec` / `EventSpec` (`on_x` → event `x`) of its `UiKitSpec` component, and list-shaped props are `Array[@UiKitSpec.Item]` (`Item::new` / `Item::separator`; selection reported by id, no per-item closures). `./scripts/check-facade-props.sh` enforces it; deliberate facade-only parameters (typed controllers, `ViewNode` slots) go on `scripts/facade-props/allow.txt` with a reason (a ratchet: stale entries fail).

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Formatting | `./scripts/check-fmt.sh` | `moon fmt` on a dirty dependency tree |
| R2 | Version string | `./scripts/check-version.sh UiKitSpec/version.mbt` | editing only one of `moon.mod` and `UiKitSpec/version.mbt` |
| R3 | Interfaces | `moon info` | hand-editing `pkg.generated.mbti` |
| R4 | Full CI gate (**once** at end) | `./scripts/ci.sh` | skipping either target |

## Guardrails

- **Write-if-changed**: Keep `moon info` and `moon fmt` idempotent.
- **Regression check**: After editing scripts or this file, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"` (one shared `_build/` + `ccache`). Never leave in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene --clean`), and keep registry pins only in `moon.mod`.
- **Temp files (`scratchpad/`)**: Put all agent temp files, logs, screenshots, and probes in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`. Never commit or import it.
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.
- **Recovery**: Missing/moved repo → re-run `mbt-workspace ws init ...`; isolated branch build → `mbt-workspace ws init --workspace-dir "$HOME/.cache/mbt/workspaces/<branch>" --override <mod>=<dir>`.

## Development & Release Workflow

- **Daily loop**: Load workspace env → edit across repos → run checks/tests → sync `pkg.generated.mbti` (`moon info`) → commit with Conventional Commits (`feat:`, `fix:`, `feat!:`/`BREAKING CHANGE:` for public API changes, `docs:`/`test:`/`chore:` for non-release changes).
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually; keep `.moonignore` / `.mbtx` prebuilds clean (`mbt-workspace ci package-audit`).
- **Milestones**: Versioning, `CHANGELOG.md`, `moon work sync` pins, `MOON_WORK=off` gating, consumer acceptance, and publishing are automated in `mbt-workspace` (`milestone plan` → `run` → `remote`; see `mbt-workspace/RELEASE_FLOW.md`).
