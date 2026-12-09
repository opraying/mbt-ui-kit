///|
/// Holt kit component part recipes extending `opraying/tailwind`'s base 80 parts.
/// Single source of truth for `UiKit` (`native+js`) across all 8 presets and custom `DesignSystemSpec`s.

///|
fn holt_kit_default_parts() -> Map[String, String] {
  let parts : Map[String, String] = Map([])
  // Badges (solid + soft status pills + dot)
  parts["badge.root.neutral"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-border bg-secondary"
  parts["badge.root.primary"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-primary shadow-2xs"
  parts["badge.root.info"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-info shadow-2xs"
  parts["badge.root.success"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-success shadow-2xs"
  parts["badge.root.warning"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-warning shadow-2xs"
  parts["badge.root.danger"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-destructive shadow-2xs"
  parts["badge.root.destructive"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full bg-destructive shadow-2xs"
  parts["badge.root.secondary"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-border bg-secondary"
  parts["badge.root.outline"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-border bg-card"
  parts["badge.root.success-soft"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-success bg-success-soft"
  parts["badge.root.warning-soft"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-warning bg-warning-soft"
  parts["badge.root.destructive-soft"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-destructive bg-destructive-soft"
  parts["badge.root.info-soft"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center gap-1.5 rounded-full border border-info bg-info-soft"
  parts["badge.label.neutral"] = "text-xs font-semibold text-secondary-foreground"
  parts["badge.label.primary"] = "text-xs font-semibold text-primary-foreground"
  parts["badge.label.info"] = "text-xs font-semibold text-info-foreground"
  parts["badge.label.success"] = "text-xs font-semibold text-success-foreground"
  parts["badge.label.warning"] = "text-xs font-semibold text-warning-foreground"
  parts["badge.label.secondary"] = "text-xs font-semibold text-secondary-foreground"
  parts["badge.label.outline"] = "text-xs font-semibold text-foreground"
  parts["badge.label.danger"] = "text-xs font-semibold text-destructive-foreground"
  parts["badge.label.destructive"] = "text-xs font-semibold text-destructive-foreground"
  parts["badge.label.success-soft"] = "text-xs font-medium text-foreground"
  parts["badge.label.warning-soft"] = "text-xs font-medium text-foreground"
  parts["badge.label.destructive-soft"] = "text-xs font-medium text-foreground"
  parts["badge.label.info-soft"] = "text-xs font-medium text-foreground"
  parts["badge.dot.success"] = "w-[6] h-[6] shrink-0 rounded-full bg-success"
  parts["badge.dot.success-soft"] = "w-[6] h-[6] shrink-0 rounded-full bg-success"
  parts["badge.dot.warning"] = "w-[6] h-[6] shrink-0 rounded-full bg-warning"
  parts["badge.dot.warning-soft"] = "w-[6] h-[6] shrink-0 rounded-full bg-warning"
  parts["badge.dot.destructive"] = "w-[6] h-[6] shrink-0 rounded-full bg-destructive"
  parts["badge.dot.destructive-soft"] = "w-[6] h-[6] shrink-0 rounded-full bg-destructive"
  parts["badge.dot.danger"] = "w-[6] h-[6] shrink-0 rounded-full bg-destructive"
  parts["badge.dot.info"] = "w-[6] h-[6] shrink-0 rounded-full bg-info"
  parts["badge.dot.info-soft"] = "w-[6] h-[6] shrink-0 rounded-full bg-info"
  parts["badge.dot.primary"] = "w-[6] h-[6] shrink-0 rounded-full bg-primary"
  parts["badge.dot.neutral"] = "w-[6] h-[6] shrink-0 rounded-full bg-muted-foreground"
  // Tone surfaces & titles
  parts["tone.surface.neutral"] = "bg-card border-(length:--border-w-control) border-border"
  parts["tone.surface.info"] = "bg-card border-(length:--border-w-control) border-info"
  parts["tone.surface.success"] = "bg-card border-(length:--border-w-control) border-success"
  parts["tone.surface.warning"] = "bg-card border-(length:--border-w-control) border-warning"
  parts["tone.surface.danger"] = "bg-card border-(length:--border-w-control) border-destructive"
  parts["tone.title.neutral"] = "text-foreground"
  parts["tone.title.info"] = "text-info"
  parts["tone.title.success"] = "text-success"
  parts["tone.title.warning"] = "text-warning"
  parts["tone.title.danger"] = "text-destructive"
  // Button lg variants & labels
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-primary text-primary-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-secondary text-secondary-foreground border-(length:--border-w-control) border-border font-semibold shadow-(--shadow-control) hover:bg-hover hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:bg-selection active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-transparent text-foreground border-(length:--border-w-control) border-border font-semibold hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-transparent text-foreground font-semibold hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-destructive text-destructive-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-destructive text-destructive-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.success.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-success text-success-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.warning.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-warning text-warning-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.root.info.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-continuous bg-info text-info-foreground font-semibold shadow-(--shadow-control) hover:opacity-90 hover:shadow-(--shadow-control-hover) focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 active:shadow-(--shadow-control-pressed) disabled:opacity-50"
  parts["button.label.primary.lg"] = "text-sm font-bold text-primary-foreground"
  parts["button.label.secondary.lg"] = "text-sm font-bold text-secondary-foreground"
  parts["button.label.outline.lg"] = "text-sm font-bold text-foreground"
  parts["button.label.ghost.lg"] = "text-sm font-bold text-foreground"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["button.label.success.lg"] = "text-sm font-bold text-success-foreground"
  parts["button.label.warning.lg"] = "text-sm font-bold text-warning-foreground"
  parts["button.label.info.lg"] = "text-sm font-bold text-info-foreground"
  // Label (weight x tone x size)
  let tones : Array[(String, String)] = [
    ("label", "text-foreground"),
    ("muted", "text-muted-foreground"),
    ("danger", "text-destructive"),
  ]
  let sizes : Array[(String, String)] = [
    ("xs", "text-xs"),
    ("sm", "text-sm"),
    ("base", "text-base"),
  ]
  for tone in tones {
    for sz in sizes {
      parts["label.regular.\{tone.0}.\{sz.0}"] = "\{sz.1} \{tone.1}"
      parts["label.bold.\{tone.0}.\{sz.0}"] = "\{sz.1} font-semibold \{tone.1}"
    }
  }
  // Kbd
  parts["kbd.root"] = "h-[24] px-2 flex-row items-center justify-center rounded-sm border border-border bg-panel"
  parts["kbd.label"] = "text-xs font-mono text-muted-foreground"
  // Avatar (size x tone + initials)
  let avatar_sizes : Array[(String, String)] = [
    ("sm", "w-[24] h-[24]"),
    ("md", "w-[32] h-[32]"),
    ("lg", "w-[40] h-[40]"),
  ]
  let avatar_tones : Array[(String, String)] = [
    ("accent", " bg-primary"),
    ("neutral", " bg-secondary"),
    ("success", " bg-success"),
    ("warning", " bg-warning"),
    ("danger", " bg-destructive"),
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
  parts["avatar.initials"] = "text-xs font-bold text-primary-foreground"
  // Skeleton
  parts["skeleton.text"] = "h-[12] w-full rounded-[4] bg-panel animate-pulse"
  parts["skeleton.block"] = "h-[40] w-full rounded-[8] bg-panel animate-pulse"
  parts["skeleton.circle"] = "w-[32] h-[32] rounded-full bg-panel animate-pulse"
  // Field & CodeInput
  parts["field.column"] = "w-full flex-col gap-1.5"
  parts["field.single"] = "w-full h-9 px-3 justify-center rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-foreground shadow-(--shadow-field) focus:border-primary focus:shadow-(--shadow-field-focus) disabled:opacity-50"
  parts["field.multi"] = "w-full h-[72] px-3 py-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-foreground shadow-(--shadow-field) focus:border-primary focus:shadow-(--shadow-field-focus) disabled:opacity-50"
  parts["code.root"] = "w-full px-3 py-1.5 rounded-[14] corner-continuous bg-background border-(length:--border-w-control) border-border font-mono text-xs text-foreground focus:border-primary"
  // Menu & ContextMenu
  parts["menu.anchor"] = "relative"
  parts["menu.backdrop"] = "bg-transparent"
  parts["menu.panel"] = "min-w-[160] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-card border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["menu.item"] = "w-full h-(--control-h-sm) px-2.5 flex-row items-center justify-between gap-4 rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-40"
  parts["menu.itemLabel"] = "text-xs text-foreground"
  // Combobox
  parts["combobox.panel"] = "min-w-[200] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-card border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["combobox.field"] = "h-(--control-h-sm) min-w-[200] px-2.5 flex-row items-center gap-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input focus:border-primary focus-within:border-primary focus-within:ring-1 focus-within:ring-ring"
  parts["combobox.list"] = "w-full flex-col"
  // Toast
  parts["toast.region.top"] = "absolute left-3 right-3 top-3 flex-col gap-2 items-center"
  parts["toast.region.bottom"] = "absolute left-3 right-3 bottom-3 flex-col gap-2 items-center"
  parts["toast.region.top-start"] = "absolute left-3 top-3 flex-col gap-2 items-start"
  parts["toast.region.top-end"] = "absolute right-3 top-3 flex-col gap-2 items-end"
  parts["toast.region.bottom-start"] = "absolute left-3 bottom-3 flex-col gap-2 items-start"
  parts["toast.region.bottom-end"] = "absolute right-3 bottom-3 flex-col gap-2 items-end"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-continuous bg-card border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["toast.title"] = "text-sm font-bold text-foreground"
  parts["toast.body"] = "text-xs text-muted-foreground"
  // Popover, Tooltip, Sheet
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-continuous bg-card border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["tooltip.panel"] = "px-2.5 py-1.5 flex-row items-center rounded-(--radius-control) corner-continuous bg-elevated border-(length:--border-w-control) border-border shadow-md"
  parts["tooltip.label"] = "text-xs font-medium text-foreground"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-card border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["sheet.backdrop"] = "bg-[#00000066]"
  // Thread, Composer, ThreadList
  parts["thread.scroll"] = "flex-1"
  parts["thread.shell"] = "w-full h-full flex-col bg-background"
  parts["thread.list"] = "w-full flex-col gap-3 p-4"
  parts["composer.bar"] = "w-full shrink-0 flex-row items-end gap-2 px-3 py-3"
  parts["composer.field"] = "flex-1 min-w-0"
  parts["threadList.shell"] = "w-full h-full flex-col bg-background"
  parts["threadList.row.selected"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-primary hover:bg-primary focus-visible:ring-2 focus-visible:ring-ring active:bg-primary"
  parts["threadList.row.idle"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-hover"
  parts["threadList.row.selectedPressScale"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-primary hover:bg-primary focus-visible:ring-2 focus-visible:ring-ring active:bg-primary active:scale-95 transition-transform"
  parts["threadList.row.idlePressScale"] = "w-full flex-row items-center gap-2 px-2 rounded-lg app-region-no-drag bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-hover active:scale-95 transition-transform"
  parts["threadList.title.selected"] = "text-sm font-bold text-primary-foreground"
  parts["threadList.title.idle"] = "text-sm text-foreground"
  parts["threadList.meta.selected"] = "text-xs text-primary-foreground"
  parts["threadList.meta.idle"] = "text-xs text-muted-foreground"
  // ToggleGroup
  parts["toggle.row"] = "flex-row flex-wrap items-center gap-1.5"
  // IconButton
  let icon_variants : Array[(String, String, String)] = [
    (
      "primary", "bg-primary hover:opacity-80 focus-visible:ring-2 focus-visible:ring-ring active:opacity-70",
      "text-xs font-bold text-primary-foreground",
    ),
    (
      "secondary", "bg-secondary hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection",
      "text-xs text-secondary-foreground",
    ),
    (
      "ghost", "bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection",
      "text-xs text-foreground",
    ),
    (
      "danger", "bg-destructive hover:opacity-80 focus-visible:ring-2 focus-visible:ring-ring active:opacity-70",
      "text-xs font-bold text-destructive-foreground",
    ),
    (
      "outline", "bg-transparent border-(length:--border-w-control) border-border hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection",
      "text-xs text-foreground",
    ),
  ]
  for iv in icon_variants {
    parts["icon.root.\{iv.0}.sm"] = "w-[28] h-[28] shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.root.\{iv.0}.md"] = "w-[32] h-[32] shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.label.\{iv.0}"] = iv.2
  }
  // Progress indeterminate
  parts["progress.indicatorIndeterminate"] = "h-full rounded-full bg-primary animate-pulse"
  // Spinner
  parts["spinner.row"] = "flex-row items-center gap-2"
  parts["spinner.sm"] = "w-[14] h-[14] shrink-0 rounded-[4] bg-primary animate-spin"
  parts["spinner.md"] = "w-[20] h-[20] shrink-0 rounded-[4] bg-primary animate-spin"
  // Callout
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-border bg-card px-3.5 py-2.5"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-info bg-info-soft px-3.5 py-2.5"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-success bg-success-soft px-3.5 py-2.5"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-warning bg-warning-soft px-3.5 py-2.5"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-continuous border-(length:--border-w-control) border-destructive bg-destructive-soft px-3.5 py-2.5"
  parts["callout.title.neutral"] = "text-xs font-bold text-foreground"
  parts["callout.title.info"] = "text-xs font-bold text-info"
  parts["callout.title.success"] = "text-xs font-bold text-success"
  parts["callout.title.warning"] = "text-xs font-bold text-warning"
  parts["callout.title.danger"] = "text-xs font-bold text-destructive"
  parts["callout.detail"] = "text-xs text-foreground"
  // Breadcrumb
  parts["breadcrumb.row"] = "flex-row flex-wrap items-center gap-1"
  parts["breadcrumb.sep"] = "text-xs text-muted-foreground"
  parts["breadcrumb.item.current"] = "h-[24] px-1 flex-row items-center"
  parts["breadcrumb.item.idle"] = "h-[24] px-1 flex-row items-center rounded-[4] bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection"
  parts["breadcrumb.label.current"] = "text-xs font-bold text-foreground"
  parts["breadcrumb.label.idle"] = "text-xs text-muted-foreground"
  // Pagination
  parts["pagination.row"] = "flex-row flex-wrap items-center gap-1"
  parts["pagination.gap"] = "w-[16] items-center justify-center"
  parts["pagination.gapLabel"] = "text-xs text-muted-foreground"
  parts["pagination.root"] = "h-(--control-h-sm) min-w-[28] px-2 flex-row items-center justify-center rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection selected:bg-primary disabled:opacity-40"
  parts["pagination.label"] = "text-xs text-foreground selected:font-bold selected:text-primary-foreground disabled:text-muted-foreground"
  // Accordion (card-styled disclosure matching Studio Inspector Rail)
  parts["accordion.root"] = "w-full flex-col gap-2.5"
  parts["accordion.item"] = "w-full flex-col rounded-(--radius-card) border-(length:--border-w-card) border-border-soft bg-card shadow-xs overflow-hidden"
  parts["accordion.trigger"] = "w-full h-10 px-3.5 flex-row items-center justify-between bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring"
  parts["accordion.content"] = "w-full flex-col"
  parts["accordion.title"] = "text-xs font-semibold text-foreground"
  parts["accordion.mark"] = "text-xs font-mono font-bold text-muted-foreground"
  parts["accordion.body"] = "w-full flex-col gap-2.5 px-3.5 pb-3.5 pt-1 text-xs text-muted-foreground"
  // Toolbar & ToolButton
  parts["toolbar.strip"] = "w-full shrink-0 flex-col"
  parts["toolbar.root"] = "w-full h-[36] shrink-0 flex-row items-center gap-2 px-3 bg-card"
  parts["toolbar.title"] = "text-sm font-semibold text-foreground"
  parts["toolbar.meta"] = "text-xs text-muted-foreground"
  parts["toolbar.spacer"] = "flex-1"
  parts["toolbar.rule"] = "w-full h-[1] shrink-0 bg-border"
  parts["toolbar.divider"] = "w-[1] h-[18] shrink-0 bg-border"
  parts["tool.button"] = "h-[24] px-2 flex-row items-center justify-center gap-1 rounded-[5] corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection checked:bg-selection checked:hover:bg-selection disabled:opacity-40"
  parts["tool.buttonLabel"] = "text-xs text-foreground checked:font-bold checked:text-primary disabled:text-muted-foreground"
  // SegmentedControl & SearchField
  parts["segment.track"] = "h-[30] p-[3] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-continuous border-(length:--border-w-control) border-border-soft bg-panel"
  parts["segment.root"] = "h-[24] px-2.5 flex-row items-center justify-center gap-1 rounded-[4] corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring checked:bg-card selected:bg-card disabled:opacity-40"
  parts["segment.label"] = "text-xs text-muted-foreground checked:font-bold checked:text-foreground selected:font-bold selected:text-foreground"
  parts["segment.count"] = "text-xs text-muted-foreground"
  parts["search.row"] = "flex-1 h-(--control-h-sm) flex-row items-center gap-2 min-w-0"
  parts["search.count"] = "shrink-0 text-xs text-muted-foreground"
  // Native kit extras
  parts["otp.slot"] = "w-9 h-10 items-center justify-center rounded-(--radius-control) bg-field border-(length:--border-w-control) border-input text-center text-sm font-mono font-bold text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["calendar.root"] = "w-[264] flex-col gap-2 p-3 rounded-(--radius-card) bg-card border-(length:--border-w-card) border-border"
  parts
}

///|
fn holt_kit_shadcn_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-primary text-primary-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-secondary text-secondary-foreground border-(length:--border-w-control) border-border font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-background border-(length:--border-w-control) border-border hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-transparent text-foreground font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-destructive text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-(--radius-panel) corner-round bg-destructive text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50"
  parts["button.label.primary.lg"] = "text-sm font-medium text-primary-foreground"
  parts["button.label.secondary.lg"] = "text-sm font-medium text-secondary-foreground"
  parts["button.label.outline.lg"] = "text-sm font-medium text-foreground"
  parts["button.label.ghost.lg"] = "text-sm font-medium text-foreground"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground"
  parts["field.single"] = "w-full h-9 px-3 justify-center rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["field.multi"] = "w-full h-[72] px-3 py-2 rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["segment.track"] = "h-[30] p-[3] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-round border-(length:--border-w-control) border-border bg-elevated"
  parts["segment.root"] = "h-[24] px-2.5 flex-row items-center justify-center gap-1 rounded-[4] corner-round bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring checked:bg-card selected:bg-card disabled:opacity-40"
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-round bg-card border border-border shadow-md"
  parts["menu.panel"] = "min-w-[160] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-card border border-border shadow-md"
  parts["combobox.panel"] = "min-w-[200] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-card border border-border shadow-md"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-round bg-card border border-border shadow-md"
  parts
}

///|
fn holt_kit_eightbit_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["button.root.primary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-border bg-primary text-primary-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.secondary.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-secondary text-secondary-foreground border-(length:--border-w-control) border-border font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.outline.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-background border-(length:--border-w-control) border-border hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.ghost.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square bg-transparent text-foreground font-medium hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-50 font-mono"
  parts["button.root.danger.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-border bg-destructive text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.root.destructive.lg"] = "h-(--control-h-lg) px-6 shrink-0 flex-row items-center justify-center gap-2 rounded-none corner-square border border-border bg-destructive text-destructive-foreground font-medium hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-75 disabled:opacity-50 shadow-(--shadow-control) font-mono"
  parts["button.label.primary.lg"] = "text-sm font-bold text-primary-foreground font-mono"
  parts["button.label.secondary.lg"] = "text-sm font-bold text-secondary-foreground font-mono"
  parts["button.label.outline.lg"] = "text-sm font-bold text-foreground font-mono"
  parts["button.label.ghost.lg"] = "text-sm font-bold text-foreground font-mono"
  parts["button.label.danger.lg"] = "text-sm font-bold text-destructive-foreground font-mono"
  parts["button.label.destructive.lg"] = "text-sm font-bold text-destructive-foreground font-mono"
  parts["badge.root.info"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-info font-mono"
  parts["badge.root.success"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-success font-mono"
  parts["badge.root.warning"] = "h-[24] px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-warning font-mono"
  parts["badge.root.destructive"] = "rounded-none corner-square font-mono"
  parts["tabs.track"] = "rounded-none corner-square border-[2] font-mono"
  parts["tab.root"] = "rounded-none corner-square font-mono"
  parts["tab.label"] = "font-mono"
  parts["dialog.panel"] = "rounded-none corner-square border-[2] shadow-(--shadow-card) font-mono"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-card rounded-none corner-square border-[2] border-border shadow-(--shadow-card) font-mono"
  parts["toast.root"] = "w-full max-w-[360] px-3 py-2 flex-col gap-1 rounded-none corner-square bg-card border-[2] border-border shadow-(--shadow-card) font-mono"
  parts["kbd.root"] = "h-[24] px-2 flex-row items-center justify-center rounded-none corner-square border-[2] border-border bg-panel font-mono"
  parts["accordion.trigger"] = "w-full h-10 px-3.5 flex-row items-center justify-between rounded-none corner-square bg-elevated border-[2] border-border hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring"
  parts
}
