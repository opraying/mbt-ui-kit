# ui-kit playground

Component authoring demo for `opraying/ui-kit` mounted in a native window.
Development-only: its own module (`opraying/ui-kit-playground`), excluded from
the published archive (`.moonignore` → `/examples/`), so `opraying/ui-kit` never
depends on `ui-native`.

| Package | Target | Role |
| --- | --- | --- |
| `App` | `native+js` | `define_component` / `KitEnv` demo app |
| `cmd/Macos` | `native` | AppKit window via `UiAppKit` |

Pure ui-kit examples that need no host stay in the root module's `examples/`
(`basic`, `custom_kit/acme`).

## Run

Attach once as a workspace member (`mbt-workspace ws init … --extra-member <path-to>/mbt-ui-kit/examples/playground`), then from this directory:

```bash
moon build --target native cmd/Macos
"$HOLT_MOON_TARGET/native/debug/build/opraying/ui-kit-playground/cmd/Macos/Macos.exe"
```
