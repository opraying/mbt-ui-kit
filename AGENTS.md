# ui-kit (`mbt-ui-kit`)

`opraying/ui-kit` (`0.5.2`, `native+js`, zero platform FFI) provides headless behaviors, component specs, the skin contract (UiKitSkinCore / UiKitSkinBuiltin / UiKitSkinTesting; no ambient theme globals), headless base primitives, and portable `UiKit` / `UiKitReactive` components. It depends only on `opraying/colors@0.4.2`, `opraying/tailwind@0.5.9`, `opraying/fabric@0.5.19`, `opraying/reactive@0.1.4`, and `opraying/ui@0.5.3`.

## Layout

| Path | Role |
| --- | --- |
| `UiKitBehaviors/` | Headless interaction state machines |
| `UiKitSpec/` | `ComponentSpec`, slots, and `AgentBridge` |
| `UiKitSkinCore/` | Skin contract, Default base part table (= required key list), `part_class`, palettes; no ambient theme |
| `UiKitSkinBuiltin/` | 8 builtin skins as lazy entries + Shadcn/8bit overlay deltas |
| `UiKitSkinTesting/` | `check_skin` admission checks |
| `UiKitBase/` | Portable headless primitives (`ui:*` tags, migrated from retired `holt/ui/base`) |
| `UiKit/` | Public entry and stateless `@Ui.ViewNode` components |
| `UiKitReactive/` | Full `@Reactive.Signal` portable component library |
| `UiKitCodegen/` | Recipe helpers |
| `examples/` | Smoke examples |
| `scripts/` | `ci.sh`, `check-fmt.sh`, `check-version.sh` |
| `README.md`, `CHANGELOG.md` | Introduction and release notes. Design notes are in `mbt-platforms/mbt-ui-kit/DESIGN.md` |

## Invariants

- **Zero platform FFI & clean dependencies**: No `extern "C"` / `extern "js"`, no host SDK imports, and zero dependency on `opraying/ui-host`, `opraying/ui-native`, or `holt`. Both targets (`native` and `js`) must pass.
- **Recipes & tokens stay semantic**: Part classes come from `opraying/tailwind@0.5.9` with semantic tokens (`text-foreground`, `bg-card`, `border-border`, `bg-primary`, `text-muted-foreground`) and valid `px` units (`[12px]`). Do not hardcode RGB in recipes or default-palette components.
- **Token-driven Signature Style physics**: `UiKitSkinCore/base_parts.mbt` `btn_common` must never hardcode `active:scale-*` or `transition-all`; keep lift/press physics driven by tokens in `UiKit/lib.mbt`.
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