# opraying/ui-kit — Consumer Guide

## Architecture

`opraying/ui-kit` separates pure interaction state machines (`UiKitBehaviors`), declarative specs (`UiKitSpec`), explicit token skins (`UiKitSkinCore` / `UiKitSkinBuiltin`), and component authoring (`UiKitAuthoring`) from `UiKitComponents`. Core kernel packages have zero FFI and zero `opraying/ui-core`/`opraying/ui-host` dependencies; peripheral widget packages build on pure `opraying/ui-core` (zero `ui-host` / OS FFI).

## Packages

- Core (8, `native+js`, zero `ui-core`/`ui-host`): `UiKitComponents` (Styled-only primary catalog facade, 79 functions / 80 specs, universal `Bind[T]` + `initial~` + `testid~`), `UiKitAuthoring`, `UiKitBehaviors`, `UiKitSpec`, `UiKitSkinCore`, `UiKitSkinBuiltin`, `UiKitSkinTesting`, `UiKitCodegen`.
- Peripheral (9, `native+js`, `ui-core` protocol only): `UiKitIcons`, `UiKitSystem` (independent portable OS-native controls, zero layout primitives, single-channel `Unit` callbacks + `Bind[T]`), `UiKitMacos`, `UiKitIos`, `UiKitAndroid`, `UiKitLinux`, `UiKitWindows`, `UiKitWeb`, `UiKitWatch`.

## Common Usage Patterns

```moonbit
// 1. Validate a custom or builtin skin before mounting
let skin = @UiKitSkinBuiltin.shadcn()
assert_eq(@UiKitSkinTesting.check_skin(skin), [])

// 2. Mount catalog components under an explicit KitEnvRef
let env_ref = @UiKitAuthoring.KitEnvRef::new(@UiKitComponents.catalog_env(skin))
let comp = @Ui.UiComp::make(
  "CardApp",
  shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
  init=fn(ctx) { ctx.set(()) },
  update=fn(ctx, _) { ctx.set(()) },
  view=fn(_, _) { @UiKitComponents.button("Confirm", variant="primary") },
)
```

- Author custom typed components with `@UiKitAuthoring.define_component_with_key`, register them in a `ComponentRegistry`, and mount with `mount_component`.

## Consumer Invariants & Pitfalls

- **Always provide `KitEnv`**: `UiKitComponents` reads `KitEnv` from `kit_env_share`; omitting it loses skin/dark-mode reactivity.
- **Independent Styled vs Native modules**: use `UiKitComponents` for Styled skin-driven components and `UiKitSystem` / `UiKit<Os>` for OS-native controls; pass `@Ui.Bind[T]` + `initial~` + `testid~` (`Realization::System` / `BindingPolicy` / `UiKit` / `UiKitBase` / `UiKitReactive` / `UiKitWidgets` were retired in v12).
- **Explicit units & semantic tokens**: custom skin parts compiled through `compile_part` / `part_class` must use semantic Tailwind tokens (`bg-card`, `text-foreground`, `border-border`) and explicit units (`[12px]`, never unitless `[12]`).
- **Validate skins with `check_skin`**: catch unknown part keys, empty/uncompiled parts, or unitless bracket lengths early in tests.
