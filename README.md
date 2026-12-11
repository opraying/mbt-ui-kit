# opraying/ui-kit

Zero-FFI, dual-target (`native + js`) headless UI behaviors, `ui-sdk.dev`-inspired Primitive Spec & Agent Bridge, the skin contract (`UiKitSkinCore` base part table + `Skin`, explicit `KitEnv` theme — no ambient globals), headless `UiKitBase` primitives, and portable `UiKit` / `UiKitReactive` component kits shared by **Holt** (`verx/base`, `holt/ui/components`, `holt/core/style/theme`), **`opraying/ui-native`**, and **Design System Studio** (`opraying/design-studio`).

## Component layer (P3)

Use the prefix-free thin functions in `opraying/ui-kit/UiKitComponents` (`button`, `switch`, `dialog`, `checkbox`, `tabs`, `select`, …). Each is one registry entry (`define_component` / `define_bag_component`) shared by MoonBit callers, guest hosts and agent actions. `UiKit` (stateless renderers) and `UiKitBase` (headless primitives) are **frozen**: maintenance only, no new public functions (CI gate `scripts/check-single-definition.sh`). New components: see `.github/pull_request_template.md`.

## Package Architecture

| Package | Responsibility |
| :--- | :--- |
| **`UiKitBehaviors`** | Ring-0 pure headless interaction state machines (`Combobox`, `Command`, `Date`, `Dock`, `MenuAim`, `ObjectModel`, `Otp`, `Select`, `Sidebar`, `Split`, `TableAxis`, `TableColumns`, `TableSelection`, `Tooltip`, `Tree`, `ColorModel`). |
| **`UiKitSpec`** | Framework-agnostic `ComponentSpec`, `PropSpec`, `EventSpec`, `SlotSpec`, `ComponentMeta` (`role`, `states`, `focusable`, `native_widget`), and `ui-sdk.dev`-inspired `AgentBridge` (`snapshot()` / `act()` / `query()` with `ActionSource::{User, Agent, Programmatic}`). |
| **`UiKitSkinCore`** | Skin contract + Default base: `Skin { name, base, parts, palette }`, `SemanticPalette` / `SkinPalette` (mandatory, never inferred from a name), the base part table = required part-key list, `part_class` / `compile_part`, `palette_from_tokens`. No ambient theme: themed rendering reads `KitEnv` (`skin` / `dark` / `window_active` signals). |
| **`UiKitSkinBuiltin`** | The eight builtin skins as lazy entries (`builtin_skins()`, `find_skin(name)`, `shadcn()`, `material3()`, …); listing constructs nothing. |
| **`UiKitSkinTesting`** | `check_skin(skin)`: unknown overlay keys, empty / uncompiled parts, unitless bracket lengths. |
| **`UiKitBase`** | Headless accessible primitives migrated from retired `holt/ui/base` using canonical `"ui:*"` tags (`zero` FFI, `zero` host/ui-native/Holt dependencies). |
| **`UiKit`** | Unified public entrypoint (`version()`, preset re-exports) and stateless `@Ui.ViewNode` components (`button`, `badge`, `card`, `switch_toggle`, `checkbox`, `tabs`, …) emitting `data-slot`, `data-state`, ARIA roles, and token-driven lift/press physics (`UiKit/lib.mbt`). |
| **`UiKitReactive`** | Full portable `@Reactive.Signal` component library (22+ component modules migrated from Holt) using semantic Tailwind tokens (`text-foreground`, `bg-card`, `border-border`, `bg-primary`, `text-muted-foreground`) and `px` lengths. |
| **`UiKitCodegen`** | Recipe pack & codegen helpers. |

## Verification

```bash
moon fmt && moon info && ./scripts/check-version.sh UiKit/lib.mbt
moon test --target native
moon test --target js
```

`./scripts/ci.sh` is the full gate. Commands and invariants are in [`AGENTS.md`](AGENTS.md).

## Changelog

See [`CHANGELOG.md`](CHANGELOG.md).

## License

Apache-2.0 (see [LICENSE](LICENSE)).
