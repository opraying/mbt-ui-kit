///|
/// Holt kit component part recipes extending `opraying/tailwind`'s base 80 parts.
/// Single source of truth for both MoonBit (`ui/components`) and TypeScript
/// (`guest/ui/default/src/kit/generated/recipe-packs.ts`, `@holt/shadcn`, `@holt/8bit`).

///|
fn holt_kit_default_parts() -> Map[String, String] {
  let parts : Map[String, String] = Map([])
  // Badge
  parts["badge.label.neutral"] = "text-xs font-medium text-label"
  parts["badge.root.info"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-full bg-accent"
  parts["badge.root.success"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-full bg-success"
  parts["badge.root.warning"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-full bg-warning"
  parts["badge.label.info"] = "text-xs font-bold text-on-accent"
  parts["badge.label.success"] = "text-xs font-bold text-on-accent"
  parts["badge.label.warning"] = "text-xs font-bold text-on-accent"
  parts["badge.label.secondary"] = "text-xs font-medium text-label"
  parts["badge.label.outline"] = "text-xs font-medium text-label"
  parts["badge.label.destructive"] = "text-xs font-bold text-destructive-foreground"
  // Tone surfaces & titles
  parts["tone.surface.neutral"] = "bg-surface border-(length:--border-w-control) border-line"
  parts["tone.surface.info"] = "bg-surface border-(length:--border-w-control) border-accent"
  parts["tone.surface.success"] = "bg-surface border-(length:--border-w-control) border-success"
  parts["tone.surface.warning"] = "bg-surface border-(length:--border-w-control) border-warning"
  parts["tone.surface.danger"] = "bg-surface border-(length:--border-w-control) border-danger"
  parts["tone.title.neutral"] = "text-label"
  parts["tone.title.info"] = "text-info"
  parts["tone.title.success"] = "text-success"
  parts["tone.title.warning"] = "text-warning"
  parts["tone.title.danger"] = "text-danger"
  // Button lg variants & labels
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-accent text-on-accent font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-elevated text-secondary-foreground border-(length:--border-w-control) border-line font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-surface border-(length:--border-w-control) border-line hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-transparent text-label font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.label.primary.lg"] = "text-sm font-bold text-on-accent"
  parts["button.label.secondary.lg"] = "text-sm font-bold text-label"
  parts["button.label.outline.lg"] = "text-sm font-bold text-label"
  parts["button.label.ghost.lg"] = "text-sm font-bold text-label"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground"
  // Label (weight x tone x size)
  let tones : Array[(String, String)] = [
    ("label", "text-label"),
    ("muted", "text-muted"),
    ("danger", "text-danger"),
  ]
  let sizes : Array[(String, String)] = [
    ("xs", "text-xs"),
    ("sm", "text-sm"),
    ("base", "text-base"),
  ]
  for tone in tones {
    for sz in sizes {
      parts["label.regular.\{tone.0}.\{sz.0}"] = "\{sz.1} \{tone.1}"
      parts["label.bold.\{tone.0}.\{sz.0}"] = "\{sz.1} font-bold \{tone.1}"
    }
  }
  // Kbd
  parts["kbd.root"] = "h-[18] px-1 flex-row items-center justify-center rounded-[4] border border-line bg-surface"
  parts["kbd.label"] = "text-xs text-muted"
  // Avatar (size x tone + initials)
  let avatar_sizes : Array[(String, String)] = [
    ("sm", "w-[24] h-[24]"),
    ("md", "w-[32] h-[32]"),
    ("lg", "w-[40] h-[40]"),
  ]
  let avatar_tones : Array[(String, String)] = [
    ("indigo", " bg-indigo-500"),
    ("blue", " bg-blue-500"),
    ("teal", " bg-teal-500"),
    ("green", " bg-green-500"),
    ("orange", " bg-orange-500"),
    ("pink", " bg-pink-500"),
    ("purple", " bg-purple-500"),
    ("red", " bg-red-500"),
    ("plain", ""),
  ]
  for asz in avatar_sizes {
    for atone in avatar_tones {
      parts["avatar.root.\{asz.0}.\{atone.0}"] = "\{asz.1} shrink-0 items-center justify-center rounded-full\{atone.1}"
    }
  }
  parts["avatar.initials"] = "text-xs font-bold text-white"
  // Skeleton
  parts["skeleton.text"] = "h-[12] w-full rounded-[4] bg-surface animate-pulse"
  parts["skeleton.block"] = "h-[40] w-full rounded-[8] bg-surface animate-pulse"
  parts["skeleton.circle"] = "w-[32] h-[32] rounded-full bg-surface animate-pulse"
  // Field & CodeInput
  parts["field.column"] = "w-full flex-col gap-1"
  parts["field.single"] = "w-full h-(--control-h-md) px-2.5 justify-center rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent"
  parts["field.multi"] = "w-full h-[72] px-2.5 py-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent"
  parts["code.root"] = "w-full px-3 py-1.5 rounded-[14] corner-continuous bg-canvas border-(length:--border-w-control) border-line font-mono text-xs text-label focus:border-accent"
  // Menu & ContextMenu
  parts["menu.anchor"] = "relative"
  parts["menu.backdrop"] = "bg-transparent"
  parts["menu.panel"] = "min-w-[160] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)"
  parts["menu.item"] = "w-full h-(--control-h-sm) px-2.5 flex-row items-center justify-between gap-4 rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-40"
  parts["menu.itemLabel"] = "text-xs text-label"
  // Combobox
  parts["combobox.panel"] = "min-w-[200] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)"
  parts["combobox.field"] = "h-(--control-h-sm) min-w-[200] px-2.5 flex-row items-center gap-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input focus:border-accent focus-within:border-accent focus-within:ring-1 focus-within:ring-accent"
  parts["combobox.list"] = "w-full flex-col"
  // Toast
  parts["toast.region.top"] = "absolute left-3 right-3 top-3 flex-col gap-2 items-center"
  parts["toast.region.bottom"] = "absolute left-3 right-3 bottom-3 flex-col gap-2 items-center"
  parts["toast.region.top-start"] = "absolute left-3 top-3 flex-col gap-2 items-start"
  parts["toast.region.top-end"] = "absolute right-3 top-3 flex-col gap-2 items-end"
  parts["toast.region.bottom-start"] = "absolute left-3 bottom-3 flex-col gap-2 items-start"
  parts["toast.region.bottom-end"] = "absolute right-3 bottom-3 flex-col gap-2 items-end"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-continuous bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)"
  parts["toast.title"] = "text-sm font-bold text-label"
  parts["toast.body"] = "text-xs text-muted"
  // Popover, Tooltip, Sheet
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-continuous bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)"
  parts["tooltip.panel"] = "px-2.5 py-1.5 flex-row items-center rounded-(--radius-control) corner-continuous bg-elevated border-(length:--border-w-control) border-line shadow-md"
  parts["tooltip.label"] = "text-xs font-medium text-label"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)"
  parts["sheet.backdrop"] = "bg-[#00000066]"
  // Thread, Composer, ThreadList
  parts["thread.scroll"] = "flex-1"
  parts["thread.shell"] = "w-full h-full flex-col bg-canvas"
  parts["thread.list"] = "w-full flex-col gap-3 p-4"
  parts["composer.bar"] = "w-full shrink-0 flex-row items-end gap-2 px-3 py-3"
  parts["composer.field"] = "flex-1 min-w-0"
  parts["threadList.shell"] = "w-full h-full flex-col bg-canvas"
  parts["threadList.row.selected"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-accent hover:bg-accent focus-visible:ring-2 focus-visible:ring-on-accent active:bg-accent"
  parts["threadList.row.idle"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-transparent hover:bg-surface focus-visible:ring-2 focus-visible:ring-accent active:bg-surface"
  parts["threadList.row.selectedPressScale"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-accent hover:bg-accent focus-visible:ring-2 focus-visible:ring-on-accent active:bg-accent active:scale-95 transition-transform"
  parts["threadList.row.idlePressScale"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-transparent hover:bg-surface focus-visible:ring-2 focus-visible:ring-accent active:bg-surface active:scale-95 transition-transform"
  parts["threadList.title.selected"] = "text-sm font-bold text-on-accent"
  parts["threadList.title.idle"] = "text-sm text-label"
  parts["threadList.meta.selected"] = "text-xs text-on-accent"
  parts["threadList.meta.idle"] = "text-xs text-muted"
  // ToggleGroup
  parts["toggle.row"] = "flex-row flex-wrap items-center gap-2"
  // IconButton
  let icon_variants : Array[(String, String, String)] = [
    (
      "primary", "bg-accent hover:opacity-80 focus-visible:ring-2 focus-visible:ring-white active:opacity-70",
      "text-xs font-bold text-on-accent",
    ),
    (
      "secondary", "bg-surface hover:opacity-80 focus-visible:ring-2 focus-visible:ring-accent active:opacity-70",
      "text-xs text-label",
    ),
    (
      "ghost", "bg-transparent hover:bg-surface focus-visible:ring-2 focus-visible:ring-accent active:bg-surface",
      "text-xs text-label",
    ),
    (
      "danger", "bg-danger hover:opacity-80 focus-visible:ring-2 focus-visible:ring-white active:opacity-70",
      "text-xs font-bold text-white",
    ),
    (
      "outline", "bg-transparent border-(length:--border-w-control) border-line hover:bg-surface focus-visible:ring-2 focus-visible:ring-accent active:bg-surface",
      "text-xs text-label",
    ),
  ]
  for iv in icon_variants {
    parts["icon.root.\{iv.0}.sm"] = "w-[28] h-[28] shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.root.\{iv.0}.md"] = "w-[32] h-[32] shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.label.\{iv.0}"] = iv.2
  }
  // Progress indeterminate
  parts["progress.indicatorIndeterminate"] = "h-full rounded-full bg-accent animate-pulse"
  // Spinner
  parts["spinner.row"] = "flex-row items-center gap-2"
  parts["spinner.sm"] = "w-[14] h-[14] shrink-0 rounded-[4] bg-accent animate-spin"
  parts["spinner.md"] = "w-[20] h-[20] shrink-0 rounded-[4] bg-accent animate-spin"
  // Callout
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-warning bg-warning-bg px-3 py-2"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-danger bg-danger-bg px-3 py-2"
  parts["callout.title.neutral"] = "text-xs font-bold text-label"
  parts["callout.title.info"] = "text-xs font-bold text-info"
  parts["callout.title.success"] = "text-xs font-bold text-success"
  parts["callout.title.warning"] = "text-xs font-bold text-warning"
  parts["callout.title.danger"] = "text-xs font-bold text-danger"
  parts["callout.detail"] = "text-xs text-label"
  // Breadcrumb
  parts["breadcrumb.row"] = "flex-row flex-wrap items-center gap-1"
  parts["breadcrumb.sep"] = "text-xs text-muted"
  parts["breadcrumb.item.current"] = "h-[24] px-1 flex-row items-center"
  parts["breadcrumb.item.idle"] = "h-[24] px-1 flex-row items-center rounded-[4] bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection"
  parts["breadcrumb.label.current"] = "text-xs font-bold text-label"
  parts["breadcrumb.label.idle"] = "text-xs text-muted"
  // Pagination
  parts["pagination.row"] = "flex-row flex-wrap items-center gap-1"
  parts["pagination.gap"] = "w-[16] items-center justify-center"
  parts["pagination.gapLabel"] = "text-xs text-muted"
  parts["pagination.root"] = "h-(--control-h-sm) min-w-[28] px-2 flex-row items-center justify-center rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection selected:bg-accent disabled:opacity-40"
  parts["pagination.label"] = "text-xs text-label selected:font-bold selected:text-on-accent disabled:text-muted"
  // Accordion
  parts["accordion.root"] = "w-full flex-col gap-1"
  parts["accordion.item"] = "w-full flex-col"
  parts["accordion.trigger"] = "w-full h-9 px-3 flex-row items-center justify-between rounded-(--radius-control) bg-elevated border-(length:--border-w-control) border-line hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection"
  parts["accordion.content"] = "w-full flex-col"
  parts["accordion.title"] = "text-xs font-semibold text-label"
  parts["accordion.mark"] = "text-xs font-mono font-bold text-muted"
  parts["accordion.body"] = "text-xs text-muted px-2 pb-2"
  // Toolbar & ToolButton
  parts["toolbar.strip"] = "w-full shrink-0 flex-col"
  parts["toolbar.root"] = "w-full h-[36] shrink-0 flex-row items-center gap-2 px-3 bg-surface"
  parts["toolbar.title"] = "text-sm font-semibold text-label"
  parts["toolbar.meta"] = "text-xs text-muted"
  parts["toolbar.spacer"] = "flex-1"
  parts["toolbar.rule"] = "w-full h-[1] shrink-0 bg-line"
  parts["toolbar.divider"] = "w-[1] h-[18] shrink-0 bg-line"
  parts["tool.button"] = "h-[24] px-2 flex-row items-center justify-center gap-1 rounded-[5] corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection checked:bg-selection checked:hover:bg-selection disabled:opacity-40"
  parts["tool.buttonLabel"] = "text-xs text-label checked:font-bold checked:text-accent disabled:text-muted"
  // SegmentedControl & SearchField
  parts["segment.track"] = "h-[30] p-[3] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-continuous border-(length:--border-w-control) border-line bg-elevated"
  parts["segment.root"] = "h-[24] px-2.5 flex-row items-center justify-center gap-1 rounded-[4] corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent checked:bg-surface selected:bg-surface disabled:opacity-40"
  parts["segment.label"] = "text-xs text-muted checked:font-bold checked:text-label selected:font-bold selected:text-label"
  parts["segment.count"] = "text-xs text-muted"
  parts["search.row"] = "flex-1 h-(--control-h-sm) flex-row items-center gap-2 min-w-0"
  parts["search.count"] = "shrink-0 text-xs text-muted"
  // Native kit extras
  parts["otp.slot"] = "w-9 h-10 items-center justify-center rounded-(--radius-control) bg-field border-(length:--border-w-control) border-input text-center text-sm font-mono font-bold text-label focus:border-accent focus:ring-1 focus:ring-accent"
  parts["calendar.root"] = "w-[264] flex-col gap-2 p-3 rounded-(--radius-card) bg-surface border-(length:--border-w-card) border-line"
  parts
}

///|
fn holt_kit_shadcn_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-accent text-on-accent font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-elevated text-secondary-foreground border-(length:--border-w-control) border-line font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-canvas border-(length:--border-w-control) border-line hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-transparent text-label font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.label.primary.lg"] = "text-sm font-medium text-on-accent"
  parts["button.label.secondary.lg"] = "text-sm font-medium text-label"
  parts["button.label.outline.lg"] = "text-sm font-medium text-label"
  parts["button.label.ghost.lg"] = "text-sm font-medium text-label"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-line bg-surface px-3 py-2"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-warning bg-warning-bg px-3 py-2"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-danger bg-danger-bg px-3 py-2"
  parts["field.single"] = "w-full h-(--control-h-md) px-2.5 justify-center rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent"
  parts["field.multi"] = "w-full h-[72] px-2.5 py-2 rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent"
  parts["segment.track"] = "h-[30] p-[3] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-round border-(length:--border-w-control) border-line bg-elevated"
  parts["segment.root"] = "h-[24] px-2.5 flex-row items-center justify-center gap-1 rounded-[4] corner-round bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent checked:bg-surface selected:bg-surface disabled:opacity-40"
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-round bg-surface border border-line shadow-md"
  parts["menu.panel"] = "min-w-[160] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-surface border border-line shadow-md"
  parts["combobox.panel"] = "min-w-[200] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-surface border border-line shadow-md"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-round bg-surface border border-line shadow-md"
  parts
}

///|
fn holt_kit_eightbit_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-line bg-accent text-on-accent font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-elevated text-secondary-foreground border-(length:--border-w-control) border-line font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-canvas border-(length:--border-w-control) border-line hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-transparent text-label font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-50 font-mono"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-line bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-5 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-line bg-danger text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.label.primary.lg"] = "text-sm font-bold text-on-accent font-mono"
  parts["button.label.secondary.lg"] = "text-sm font-bold text-label font-mono"
  parts["button.label.outline.lg"] = "text-sm font-bold text-label font-mono"
  parts["button.label.ghost.lg"] = "text-sm font-bold text-label font-mono"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground font-mono"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground font-mono"
  parts["badge.root.info"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-accent font-mono"
  parts["badge.root.success"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-success font-mono"
  parts["badge.root.warning"] = "h-[20] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-warning font-mono"
  parts["badge.root.destructive"] = "rounded-none corner-square font-mono"
  parts["badge.label.neutral"] = "text-xs font-medium text-label font-mono"
  parts["badge.label.info"] = "text-xs font-bold text-on-accent font-mono"
  parts["badge.label.success"] = "text-xs font-bold text-on-accent font-mono"
  parts["badge.label.warning"] = "text-xs font-bold text-on-accent font-mono"
  parts["badge.label.danger"] = "text-xs font-bold text-destructive-foreground font-mono"
  parts["badge.label.accent"] = "text-xs font-bold text-on-accent font-mono"
  parts["badge.label.secondary"] = "text-xs font-medium text-label font-mono"
  parts["badge.label.outline"] = "text-xs font-medium text-label font-mono"
  parts["badge.label.destructive"] = "text-xs font-bold text-destructive-foreground font-mono"
  parts["field.single"] = "w-full h-(--control-h-md) px-2.5 justify-center rounded-none corner-square bg-field border-[2] border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent font-mono"
  parts["field.multi"] = "w-full h-[72] px-2.5 py-2 rounded-none corner-square bg-field border-[2] border-input text-sm text-label focus:border-accent focus:ring-1 focus:ring-accent font-mono"
  parts["tabs.track"] = "rounded-none corner-square border-[2] font-mono"
  parts["tab.root"] = "rounded-none corner-square font-mono"
  parts["tab.label"] = "font-mono"
  parts["breadcrumb.item.idle"] = "h-[24] px-1 flex-row items-center rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection font-mono"
  parts["breadcrumb.label.current"] = "text-xs font-bold text-label font-mono"
  parts["breadcrumb.label.idle"] = "text-xs text-muted font-mono"
  parts["stepper.control"] = "rounded-none corner-square border-[2] font-mono"
  parts["dialog.panel"] = "rounded-none corner-square border-[2] shadow-(--shadow-card) font-mono"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-surface rounded-none corner-square border-[2] border-line shadow-(--shadow-card) font-mono"
  parts["segment.track"] = "h-[30] p-[3] shrink-0 flex-row items-center gap-1 rounded-none corner-square border-[2] border-line bg-elevated font-mono"
  parts["segment.root"] = "h-[24] px-2.5 flex-row items-center justify-center gap-1 rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent checked:bg-surface selected:bg-surface disabled:opacity-40 font-mono"
  parts["segment.label"] = "text-xs font-mono text-muted checked:font-bold checked:text-label selected:font-bold selected:text-label"
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-none corner-square border-[2] border-line bg-surface shadow-(--shadow-card) font-mono"
  parts["menu.panel"] = "min-w-[160] flex-col gap-0.5 p-1 rounded-none corner-square border-[2] border-line bg-surface shadow-(--shadow-card) font-mono"
  parts["combobox.panel"] = "min-w-[200] max-h-56 flex-col gap-0.5 p-1 rounded-none corner-square border-[2] border-line bg-surface shadow-(--shadow-card) font-mono"
  parts["tooltip.panel"] = "px-2.5 py-1.5 flex-row items-center rounded-none corner-square bg-elevated border-[2] border-line shadow-(--shadow-control) font-mono"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-none corner-square bg-surface border-[2] border-line shadow-(--shadow-card) font-mono"
  parts["kbd.root"] = "h-[18] px-1 flex-row items-center justify-center rounded-none corner-square border-[2] border-line bg-surface font-mono"
  parts["accordion.trigger"] = "w-full h-9 px-3 flex-row items-center justify-between rounded-none corner-square bg-elevated border-[2] border-line hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection font-mono"
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-none corner-square border-[2] border-line bg-surface px-3 py-2 font-mono"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-none corner-square border-[2] border-line bg-surface px-3 py-2 font-mono"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-none corner-square border-[2] border-line bg-surface px-3 py-2 font-mono"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-none corner-square border-[2] border-warning bg-warning-bg px-3 py-2 font-mono"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-none corner-square border-[2] border-danger bg-danger-bg px-3 py-2 font-mono"
  parts["toolbar.root"] = "w-full h-[36] shrink-0 flex-row items-center gap-2 px-3 bg-surface font-mono"
  parts["tool.button"] = "h-[24] px-2 flex-row items-center justify-center gap-1 rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection checked:bg-selection checked:hover:bg-selection disabled:opacity-40 font-mono"
  parts["otp.slot"] = "w-9 h-10 items-center justify-center rounded-none corner-square bg-surface border-[2] border-line text-center text-sm font-mono font-bold text-label focus:border-accent"
  parts["calendar.root"] = "w-[264] flex-col gap-2 p-3 rounded-none corner-square bg-surface border-[2] border-line shadow-(--shadow-card) font-mono"
  parts
}
