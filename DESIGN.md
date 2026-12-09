# `mbt-ui-kit` (`opraying/ui-kit`) Architecture & Component System Design

> **Status**: Active Architecture Blueprint (`v0.1.0` MVP live, `staging/holt-import/` baseline imported)
> **Targets**: `supported_targets = "native+js"` (zero platform FFI, zero host/GPU/VM imports)
> **Upstream Dependencies**: `opraying/colors@0.4.1`, `opraying/tailwind@0.5.0`, `opraying/fabric@0.5.6`, `opraying/reactive`, `opraying/ui`
> **Downstream Consumers**:
> - **`opraying/ui-native`**: Native 6-platform hosts (AppKit / UIKit / GTK / Android / Win32 / DOM) + future full **Studio Design** app built directly with `UiKit` components
> - **`holt`**: Native (Effect-UI & View DSL), TS (JSX Signal & Effect-UI), mbt-js (Effect-UI)

---

## 1. Design Philosophy & Ecosystem Role

`opraying/ui-kit` is the **single source of truth** for headless UI behaviors, component primitive contracts, design-system Tailwind recipes, agent-drivable interaction hooks, and portable composed components.

It merges three proven foundations:
1. **`ui-sdk.dev` (Vercel Labs)**: Behavior-first composition (`Behaviors`), declarative `SlotSpec` (`data-slot` / `data-state`), and first-class **`AgentBridge`** (`snapshot` / `query` / `act` with `ActionSource` auditing).
2. **Holt `core/element` (67 headless controls)**: Battle-tested `ComponentSpec` / `ComponentMeta`, 5-node `ElKind` (`View | Text | Input | Scroll | Image`), 11-bit `STATE_*` mask, portal-transparent `TreeContext`, `GroupBook`, 4-state `Presence`, `OpenState`, `RovingFocus`, RTL `KeyEnv`, Fenwick virtual `ListState`, and 18 `native_widget` system-chrome opt-ins.
3. **`opraying/tailwind@0.5.0` + `opraying/colors@0.4.1`**: Multi-dimensional `DesignSystemSpec` (13 dimensions: OKLCH/APCA light/dark palettes, token-painted `BoxShadowSpec`, physical `springs`, sanitized `vars`, `corner_curve`, 6 `SurfaceStyle`s, 5 Signature `StyleRecipe`s, 4 HOLT `SemanticFamily`s) compiled through one shared front-end to both CSS (`TailwindSheet`) and native visuals (`FabricStyle::StyleEngine` + zero-layout `ColorOnlyThemePass`).

**Explicit non-goal**: `mbt-ui-kit` does **not** own a full Studio web app or OS drivers. It may keep minimal headless/smoke fixtures, while **`mbt-ui-native`** will host the full Studio Design application using `UiKit` components directly.

---

## 2. Five-Layer Architecture (L0 → L4)

```text
L4 · Composed Kit & Multi-Target Projections (`UiKit`, `UiKitCodegen`)
     • Core Controls (~25) · Compound Overlays & Nav (~15) · Data & Workbench (~10)
     • First-class `@Ui.ViewNode` components (consumed directly by `mbt-ui-native`, Studio, Holt Effect-UI)
     • Multi-target Codegen (TS JSX, TS Effect-UI, mbt-js Effect-UI, Agent Skill JSON/MD)
         ▲
L3 · Deep Tailwind Styling & Recipes (`UiKitRecipes`)
     • 80 base + 236 extended part keys SSOT (`design_parts.mbt`)
     • SlotSpec ↔ PartKey 1:1 binding, `cn_merge` override channel, zero hardcoded RGB
     • 8 built-in presets (`Default`, `Shadcn`, `8bit`, `Cartridge`, `Tokyo90s`, `Material3`, `AppleHig`, `WinUI3`) + 4 Families
         ▲
L2 · Headless Primitives Kernel (`UiKitPrimitives` — migrating 67 controls from `staging/holt-import/element/`)
     • 5 host primitives (`View | Text | Input | Scroll | Image`) + coalesced `TreeOp` stream
     • Portal-transparent `TreeContext[T]`, document-order `ContextBook`, `GroupBook`, `ComponentSurface`
     • Zero `holt/core` / `holt/spec` / `holt/core/layout` imports
         ▲
L1 · Primitive Spec, Slots & Agent Bridge (`UiKitSpec`)
     • `ComponentSpec`, `PropSpec`, `EventSpec`, `SlotSpec`, `ComponentMeta`
     • 11-bit canonical `STATE_*` flags + `AxRole` / `NativeWidgetKind` constants
     • `AgentRegistry` (`snapshot()` / `query()` / `act()` / `ActionSource::{User, Agent, Programmatic}`)
         ▲
L0 · Atomic Behaviors (`UiKitBehaviors`)
     • Pure, zero-DOM, zero-node state & interaction machines:
       [Done in v0.1.0] Combobox, CommandPalette, Date, Dock, MenuAim, ObjectModel, Otp, Select,
                        SidebarShell, Split, TableAxis, TableColumns, TableSelection, Tooltip, TreeFlat, ColorModel
       [Next in Phase A] OpenState, Presence (4-state), OverlayPlace (flip/clamp/touch-sheet),
                         RovingFocus, Typeahead, KeyEnv (Apple Cmd/Ctrl + RTL), VirtualList (Fenwick)
```

---

## 3. Deep Tailwind Binding Contract (`L3`)

Every component in `UiKit` follows four strict styling invariants so **one component tree renders accurately across all 8 skins and both CSS + Native Fabric backends**:

1. **Zero Hardcoded Colors**: Components never pass 24-bit RGB literals or `.bg(0x...)`. All paint comes from semantic Tailwind utilities (`bg-surface`, `bg-card`, `bg-accent`, `text-label`, `text-muted`, `text-on-accent`, `border-line`, `border-field-edge`, `ring-focus-halo`, `shadow-(--shadow-card)`). This guarantees **100% zero-layout `FabricStyle::ColorOnlyThemePass`** on theme/dark-mode switches.
2. **Slot-to-Part Binding + Conflict-Aware Overrides**:
   - Every visual sub-element has a stable `data-slot` (from `UiKitSpec::SlotSpec`) and resolves its base classes via `part_class(design, part_key, extra~)`.
   - `extra` overrides are merged via `TailwindMerge::cn_merge`, preserving variant prefixes (`hover:`, `focus-visible:`, `checked:`, `selected:`, `disabled:`, `dark:`).
3. **Full 13-Dimension `DesignSystemSpec` Consumption**:
   - **Shadows**: Token-painted `shadow-(--shadow-card)`, `shadow-(--shadow-control)`, `shadow-(--shadow-control-hover)`, `shadow-(--shadow-field-focus)` automatically recolor on light/dark and adapt across `Soft` / `Tactile` / `Pixel` / `Tonal` / `Glass` / `Mica`.
   - **Motion & Springs**: Interactive controls bind `duration-fast` / `duration-normal` and `ease-spring-snappy` / `ease-spring-bouncy` (emitting CSS `linear()` on web and `(stiffness, damping, mass)` physics tuples on native).
   - **Surface Personality (`DesignTokens.vars`)**: Backdrop blur (`--surface-backdrop`), press travel (`--press-x`/`--press-y`/`--press-scale`), label casing/tracking, and inactive-window dimming flow purely through `DesignSystemSpec`.
4. **Dual Chrome Coexistence (`Styled` vs `System`)**:
   - `ComponentMeta.native_widget` marks the 18 controls that have OS-native counterparts (`Button`, `Checkbox`, `Switch`, `Radio`, `Slider`, `Stepper`, `TextField`, `SearchField`, `SecureField`, `TextArea`, `Progress`, `Select`, `DatePicker`, `ColorWell`, `Popover`, `Dialog`, `AlertDialog`, `Glass`).
   - `UiKit` styled components emit `ChromeMode::Styled` with Tailwind classes; OS-native wrappers emit `ChromeMode::System` with zero Tailwind box classes, sharing the exact same `UiKitSpec` & `AgentBridge`.

---

## 4. Complex Component Composition Patterns

To scale cleanly from simple buttons to `Combobox`, `Menu`, `Dialog`, `DataTable`, and `SplitView`, all compound components follow 5 standardized patterns extracted from `holt/core/element` + `ui-sdk.dev`:

1. **Unified Controlled / Uncontrolled State (`OpenState` & `ValueState`)**:
   - Accept optional controlled value + `default_*` seed + `on_*_change(next, reason)`.
   - Internal state updates only when uncontrolled; events always carry `OpenChangeReason` / `ActionSource`.
2. **Portal-Transparent Context & Document-Order Groups**:
   - Compound parents (`Tabs`, `Accordion`, `Menu`, `RadioGroup`, `ToggleGroup`, `Select`) expose shared state via `TreeContext[Group]`.
   - Overlays lifted into a Portal/Layer retain logical ancestry to their owner so `MenuItem` inside a `Menu` popup resolves its parent `Menu` context and re-sorts in document order.
3. **Active Descendant (`STATE_HIGHLIGHTED`) vs Real Focus (`RovingFocus`)**:
   - Horizontal/grid toolbars (`Tabs`, `RadioGroup`, `ToggleGroup`, `Toolbar`) use `RovingFocus` (single Tab stop, RTL-aware arrow keys).
   - Popup lists (`Menu`, `Select`, `Combobox`, `Command`) keep real focus on the trigger/input and drive item highlight via `STATE_HIGHLIGHTED` + `Reveal` scroll-into-view + single-char `Typeahead`.
4. **4-State Presence Lifecycle (`Closed → Starting → Open → Ending → Closed`)**:
   - Overlays and collapsible panels emit `data-state="open|closed"` plus `data-starting` / `data-ending` hooks so enter/exit transitions work identically in CSS (`@starting-style` / transitions) and Native `FabricStyle` (`TransitionTracker`), auto-skipping under `reduce_motion`.
5. **Built-in Agent Observability & Control**:
   - Every stateful primitive registers with `AgentRegistry` (when mounted in an agent-enabled scope), exposing `snapshot()` (role, label, state map, available actions) and `act(action, payload, source=Agent)` so AI agents and deterministic headless tests drive the exact same semantic API as human users.

---

## 5. Component Taxonomy (Core vs Pro vs Domain)

To prevent heavy domain widgets from bloating core apps, components are strictly partitioned:

| Tier | Scope | Components | Lives In |
| :--- | :--- | :--- | :--- |
| **Tier 1: Core Primitives & Form Controls** | Lightweight, everyday UI (~25) | `Button`, `IconButton`, `Link`, `Badge`, `Avatar`, `AvatarGroup`, `Card`, `Callout`, `Separator`, `Skeleton`, `Spinner`, `Kbd`, `Label`, `Switch`, `Checkbox`, `Radio`/`RadioGroup`, `Toggle`/`ToggleGroup`, `Slider`, `Stepper`, `NumberInput`, `TextField`, `SearchField`, `SecureField`, `TextArea`, `OtpInput`, `Progress`, `Field` | `opraying/ui-kit` (`UiKit`) |
| **Tier 2: Compound Overlays & Navigation** | Portal, focus, roving, presence (~15) | `Dialog`, `AlertDialog`, `Sheet`, `Popover`, `Tooltip`, `HoverCard`, `Menu`/`MenuItem`, `ContextMenu`, `Submenu`, `Select`, `Combobox`, `CommandPalette`, `Tabs`, `Accordion`/`Collapsible`, `Toolbar`, `Breadcrumb`, `Pagination`, `Toast`/`ToastStack` | `opraying/ui-kit` (`UiKit`) |
| **Tier 3: Data & Workbench** | Virtualized / complex layout (~10) | `VirtualList`, `DataTable`, `TreeView`, `SplitView`/`Resizable`, `SidebarShell`, `Dock`, `Calendar`, `DatePicker`, `TimeField`, `Carousel`, `ColorPicker`/`ColorWell`/`ColorField`, `ObjectInspector` | `opraying/ui-kit` (`UiKitPro`) |
| **Tier 4: Domain / Heavy Widgets** | Specialized engines (NOT in `ui-kit`) | `RichEditor`, `Markdown`, `CodeView`, `TerminalView`, `Charts`, AI `Thread`/`Message`/`Composer` | `holt/widgets/*` or dedicated packages |

---

## 6. Phased Implementation Roadmap

- **Phase A (`v0.1.x` — Complete L0 Behaviors)**:
  - Extract `OpenState`, `Presence`, `OverlayPlace`, `RovingFocus`, `Typeahead`, `KeyEnv`, and Fenwick `VirtualList` (`ListState`) from `staging/holt-import/element/` into `UiKitBehaviors` with full native+js unit tests.
- **Phase B (`v0.2.x` — Decouple L2 `UiKitPrimitives`)**:
  - Migrate the 67 controls from `staging/holt-import/element/` into `UiKitPrimitives` by replacing `@core`/`@spec`/`@layout` with `UiKitSpec` + `UiKitBehaviors` + `opraying/fabric`.
  - Wire automatic `AgentBridge` registration onto `ComponentSurface`.
- **Phase C (`v0.3.x` — Complete L3 Recipes + L4 `UiKit` & `UiKitPro`)**:
  - Expand `UiKitRecipes` part keys to cover all new `opraying/tailwind@0.5.0` surface tokens (`field-edge`, `focus-halo`, `window`, `surface-container-*`, `shadow-(--shadow-control-hover)`, `ease-spring-*`).
  - Build out Tier 1–3 `@Ui.ViewNode` components (pure semantic Tailwind, zero hardcoded RGB) + `UiKitCodegen` for TS JSX / Effect-UI / Agent Skill index.
- **Phase D (`v0.4.x` — Consumer Convergence & Native Studio)**:
  - **`mbt-ui-native`**: Import `opraying/ui-kit`, wire `UiKitPrimitives` / `UiKit` onto `UiNativeReconciler`, and build the full **Studio Design** app directly using `UiKit` components.
  - **`holt`**: Switch `holt/ui/base/state`, `holt/core/element`, and `holt/core/style/design_parts.mbt` to consume `opraying/ui-kit`, eliminating duplicate code and retiring the 24-bit RGB inline overrides in `ui/components/`.
