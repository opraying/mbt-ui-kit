# opraying/ui-kit

Zero-FFI, dual-target (`native + js`) headless UI behaviors, `ui-sdk.dev`-inspired Primitive Spec & Agent Bridge, 236-key `DesignSystemSpec` part recipes, and portable component kit shared by **Holt** (Native / TS / mbt-js), **`opraying/ui-native`**, and **Design System Studio**.

## Package Architecture

| Package | Responsibility |
| :--- | :--- |
| **`UiKitBehaviors`** | Ring-0 pure headless interaction state machines (16 controllers ported from `holt/ui/base/state`: `Combobox`, `Command`, `Date`, `Dock`, `MenuAim`, `ObjectModel`, `Otp`, `Select`, `Sidebar`, `Split`, `TableAxis`, `TableColumns`, `TableSelection`, `Tooltip`, `Tree`, `ColorModel`). |
| **`UiKitSpec`** | Framework-agnostic `ComponentSpec`, `PropSpec`, `EventSpec`, `SlotSpec`, `ComponentMeta` (`role`, `states`, `focusable`, `native_widget`), and `ui-sdk.dev`-inspired `AgentBridge` (`snapshot()` / `act()` / `query()` with `ActionSource::{User, Agent, Programmatic}`). |
| **`UiKitRecipes`** | 236-key component part recipes SSOT (ported from `holt/core/style/design_parts.mbt`) bound to `opraying/tailwind@0.5.0` (`default`, `shadcn`, `8bit`, 5 Signature Styles, and 4 HOLT Families) — 100% semantic Tailwind classes, zero hardcoded RGB. |
| **`UiKit`** | Unified public entrypoint (`version()`, preset re-exports) and portable `@Ui.ViewNode` components (`button`, `badge`, `card`, `switch_toggle`, `checkbox`, `tabs`, …) emitting `data-slot`, `data-state`, ARIA roles, and `DesignSystemSpec`-resolved Tailwind classes. |

## Initial Holt Source Staging

`staging/holt-import/` holds the unmodified initial snapshot of `holt/core/element`, `holt/ui/base`, `holt/ui/components`, `holt/ui/icons`, and `holt/guest/ui/default/src/kit` (excluded from builds via `.moonignore`) for incremental decoupling and migration into `UiKitBehaviors` / `UiKitSpec` / `UiKitRecipes` / `UiKit`.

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
