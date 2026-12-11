// Pure-MoonBit headless behaviors, primitive specs, agent bridge, design-system part recipes,
// and portable UI kit (`native + js`, zero platform FFI).
// Shared by `holt`, `opraying/ui-native`, and Design System Studio.

name = "opraying/ui-kit"

version = "0.7.25"

repository = "https://github.com/opraying/mbt-ui-kit"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "ui",
  "ui-kit",
  "ui-sdk",
  "headless",
  "components",
  "design-system",
  "tailwind",
  "agent",
  "moonbit",
]

preferred_target = "native"

supported_targets = "native+js"

description = "Zero-FFI cross-platform headless UI behaviors, ui-sdk.dev-inspired Primitive Spec & Agent Bridge, 236-key DesignSystemSpec part recipes, and portable component kit for MoonBit (native + js)"

import {
  "opraying/colors@0.4.2",
  "opraying/tailwind@0.5.11",
  "opraying/fabric@0.5.23",
  "opraying/reactive@0.1.6",
  "opraying/ui@0.5.9",
  "opraying/ui-host@0.1.35",
}
