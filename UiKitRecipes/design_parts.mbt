///|
/// Holt kit component part recipes extending `opraying/tailwind`'s base 80 parts.
/// Single source of truth for `UiKit` (`native+js`) across all 8 presets and custom `DesignSystemSpec`s.

///|
fn holt_kit_default_parts() -> Map[String, String] {
  let parts : Map[String, String] = Map([])
  // Badges (solid + soft status pills + dot)
  parts["badge.root.neutral"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-full border border-border bg-secondary"
  parts["badge.root.secondary"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-full border border-border bg-secondary"
  parts["badge.root.outline"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-full border border-border bg-card [backdrop-filter:var(--surface-backdrop)]"
  let solid_badge_tones : Array[(String, String, String)] = [
    ("primary", "primary", "primary-foreground"),
    ("accent", "primary", "primary-foreground"),
    ("info", "info", "info-foreground"),
    ("success", "success", "success-foreground"),
    ("warning", "warning", "warning-foreground"),
    ("danger", "destructive", "destructive-foreground"),
    ("destructive", "destructive", "destructive-foreground"),
  ]
  for bt in solid_badge_tones {
    let (tone, bg, fg) = bt
    parts["badge.root.\{tone}"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-full bg-\{bg} text-\{fg} shadow-(--shadow-2xs) [--tw-shadow-color:var(--color-\{bg}-edge)]"
    parts["badge.label.\{tone}"] = "text-xs font-semibold text-\{fg} [text-transform:var(--label-case)] [letter-spacing:var(--label-tracking)] whitespace-nowrap"
  }
  for st in ["success-soft", "warning-soft", "destructive-soft", "info-soft"] {
    let btone = if st == "success-soft" {
      "success"
    } else if st == "warning-soft" {
      "warning"
    } else if st == "destructive-soft" {
      "destructive"
    } else {
      "info"
    }
    parts["badge.root.\{st}"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-full border border-\{btone} bg-\{st}"
    parts["badge.label.\{st}"] = "text-xs font-medium text-foreground whitespace-nowrap"
  }
  parts["badge.label.neutral"] = "text-xs font-semibold text-secondary-foreground whitespace-nowrap"
  parts["badge.label.secondary"] = "text-xs font-semibold text-secondary-foreground whitespace-nowrap"
  parts["badge.label.outline"] = "text-xs font-semibold text-foreground whitespace-nowrap"
  parts["badge.dot.success"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-success"
  parts["badge.dot.success-soft"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-success"
  parts["badge.dot.warning"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-warning"
  parts["badge.dot.warning-soft"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-warning"
  parts["badge.dot.destructive"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-destructive"
  parts["badge.dot.destructive-soft"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-destructive"
  parts["badge.dot.danger"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-destructive"
  parts["badge.dot.info"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-info"
  parts["badge.dot.info-soft"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-info"
  parts["badge.dot.primary"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-primary"
  parts["badge.dot.neutral"] = "w-1.5 h-1.5 shrink-0 rounded-full bg-muted-foreground"
  // Surfaces (frosted glass backdrop when DesignSystemSpec enables --surface-backdrop)
  parts["card.root"] = "p-6 rounded-(--radius-card) bg-card [backdrop-filter:var(--surface-backdrop)] text-card-foreground border border-border shadow-(--shadow-card) flex flex-col gap-5 min-w-0"
  parts["dialog.panel"] = "w-full max-w-md p-6 rounded-(--radius-card) bg-popover [backdrop-filter:var(--surface-backdrop)] text-popover-foreground border border-border shadow-2xl flex flex-col gap-4 transition-all duration-200"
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
  // Buttons: all sizes (sm | md | lg | icon) x all variants with Signature-Style tokens
  let btn_common = "inline-flex flex-row items-center justify-center gap-2 shrink-0 rounded-(--radius-control) focus-visible:ring-2 focus-visible:ring-ring disabled:opacity-50 transition-all duration-150 active:scale-[0.98]"
  let btn_sizes : Array[(String, String, String)] = [
    ("sm", "h-7 px-3", "text-xs"),
    ("md", "h-9 px-4", "text-sm"),
    ("lg", "h-11 px-6", "text-base"),
    ("icon", "w-9 h-9", "text-base"),
  ]
  let btn_variants : Array[(String, String, String)] = [
    (
      "primary", "bg-primary text-primary-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-primary-edge)] hover:[filter:var(--hover-filter)]",
      "text-primary-foreground",
    ),
    (
      "secondary", "bg-secondary text-secondary-foreground border border-border shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-secondary-edge)] hover:bg-hover",
      "text-secondary-foreground",
    ),
    (
      "outline", "bg-transparent text-foreground border border-border hover:bg-hover",
      "text-foreground",
    ),
    (
      "ghost", "bg-transparent text-foreground border-0 hover:bg-hover", "text-foreground",
    ),
    (
      "danger", "bg-destructive text-destructive-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-destructive-edge)] hover:[filter:var(--hover-filter)]",
      "text-destructive-foreground",
    ),
    (
      "destructive", "bg-destructive text-destructive-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-destructive-edge)] hover:[filter:var(--hover-filter)]",
      "text-destructive-foreground",
    ),
    (
      "success", "bg-success text-success-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-success-edge)] hover:[filter:var(--hover-filter)]",
      "text-success-foreground",
    ),
    (
      "warning", "bg-warning text-warning-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-warning-edge)] hover:[filter:var(--hover-filter)]",
      "text-warning-foreground",
    ),
    (
      "info", "bg-info text-info-foreground border-0 shadow-(--shadow-control) hover:shadow-(--shadow-control-hover) active:shadow-(--shadow-control-pressed) [--tw-shadow-color:var(--color-info-edge)] hover:[filter:var(--hover-filter)]",
      "text-info-foreground",
    ),
  ]
  for bs in btn_sizes {
    let (sk, sc, lsz) = bs
    for bv in btn_variants {
      let (vk, vc, fg) = bv
      parts["button.root.\{vk}.\{sk}"] = "\{btn_common} \{sc} \{vc}"
      let lbl = "\{lsz} \{fg} [font-weight:var(--label-weight)] [text-transform:var(--label-case)] [letter-spacing:var(--label-tracking)]"
      parts["button.label.\{vk}.\{sk}"] = lbl
      if sk == "md" {
        parts["button.label.\{vk}"] = lbl
      }
    }
  }
  parts["button.root"] = parts["button.root.primary.md"]
  parts["button.label"] = parts["button.label.primary"]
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
  parts["kbd.root"] = "h-6 px-2 flex-row items-center justify-center rounded-sm border border-border bg-panel"
  parts["kbd.label"] = "text-xs font-mono text-muted-foreground"
  // Avatar (size x tone + initials)
  let avatar_sizes : Array[(String, String)] = [
    ("sm", "w-6 h-6"),
    ("md", "w-8 h-8"),
    ("lg", "w-10 h-10"),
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
  parts["skeleton.text"] = "h-3 w-full rounded-sm bg-panel animate-pulse"
  parts["skeleton.block"] = "h-10 w-full rounded-lg bg-panel animate-pulse"
  parts["skeleton.circle"] = "w-8 h-8 rounded-full bg-panel animate-pulse"
  // Field & CodeInput
  parts["field.column"] = "w-full flex-col gap-1.5"
  parts["field.single"] = "w-full h-9 px-3 justify-center rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-foreground shadow-(--shadow-field) focus:border-primary focus:shadow-(--shadow-field-focus) disabled:opacity-50"
  parts["field.multi"] = "w-full h-[72px] px-3 py-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input text-sm text-foreground shadow-(--shadow-field) focus:border-primary focus:shadow-(--shadow-field-focus) disabled:opacity-50"
  parts["code.root"] = "w-full px-3 py-1.5 rounded-[14px] corner-continuous bg-background border-(length:--border-w-control) border-border font-mono text-xs text-foreground focus:border-primary"
  // Menu & ContextMenu
  parts["menu.anchor"] = "relative"
  parts["menu.backdrop"] = "bg-transparent"
  parts["menu.panel"] = "min-w-[160px] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["menu.item"] = "w-full h-(--control-h-sm) px-2.5 flex-row items-center justify-between gap-4 rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection disabled:opacity-40"
  parts["menu.itemLabel"] = "text-xs text-foreground"
  // Combobox
  parts["combobox.panel"] = "min-w-[200px] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-continuous bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["combobox.field"] = "h-(--control-h-sm) min-w-[200px] px-2.5 flex-row items-center gap-2 rounded-(--radius-control) corner-continuous bg-field border-(length:--border-w-control) border-input focus:border-primary focus-within:border-primary focus-within:ring-1 focus-within:ring-ring"
  parts["combobox.list"] = "w-full flex-col"
  // Toast
  parts["toast.region.top"] = "absolute left-3 right-3 top-3 flex-col gap-2 items-center"
  parts["toast.region.bottom"] = "absolute left-3 right-3 bottom-3 flex-col gap-2 items-center"
  parts["toast.region.top-start"] = "absolute left-3 top-3 flex-col gap-2 items-start"
  parts["toast.region.top-end"] = "absolute right-3 top-3 flex-col gap-2 items-end"
  parts["toast.region.bottom-start"] = "absolute left-3 bottom-3 flex-col gap-2 items-start"
  parts["toast.region.bottom-end"] = "absolute right-3 bottom-3 flex-col gap-2 items-end"
  parts["toast.root"] = "w-full max-w-[360px] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-continuous bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card)"
  parts["toast.title"] = "text-sm font-bold text-foreground"
  parts["toast.body"] = "text-xs text-muted-foreground"
  // Popover, Tooltip, Sheet
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-continuous bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card) transition-all duration-200"
  parts["tooltip.panel"] = "px-2.5 py-1.5 flex-row items-center rounded-(--radius-control) corner-continuous bg-elevated border-(length:--border-w-control) border-border shadow-md"
  parts["tooltip.label"] = "text-xs font-medium text-foreground"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card) transition-all duration-200"
  parts["sheet.backdrop"] = "bg-[#00000066]"
  // Switch & Tabs micro-interactions (no unitless [digits])
  parts["switch.track"] = "w-[40px] h-[24px] p-[2px] shrink-0 flex-row items-center rounded-full bg-raised checked:bg-primary hover:opacity-90 focus-visible:ring-2 focus-visible:ring-ring active:opacity-80 disabled:opacity-40 transition-all duration-150"
  parts["switch.thumb"] = "w-[20px] h-[20px] rounded-full bg-card shadow-sm transition-all duration-150"
  parts["tab.root"] = "h-8 px-3.5 flex-row items-center justify-center rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-card selected:bg-card selected:shadow-xs disabled:opacity-40 transition-colors duration-150"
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
    parts["icon.root.\{iv.0}.sm"] = "w-7 h-7 shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.root.\{iv.0}.md"] = "w-8 h-8 shrink-0 flex-row items-center justify-center rounded-(--radius-control) corner-continuous \{iv.1} disabled:opacity-40"
    parts["icon.label.\{iv.0}"] = iv.2
  }
  // Progress indeterminate
  parts["progress.indicatorIndeterminate"] = "h-full rounded-full bg-primary animate-pulse"
  // Spinner
  parts["spinner.row"] = "flex-row items-center gap-2"
  parts["spinner.sm"] = "w-3.5 h-3.5 shrink-0 rounded-sm bg-primary animate-spin"
  parts["spinner.md"] = "w-5 h-5 shrink-0 rounded-sm bg-primary animate-spin"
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
  parts["breadcrumb.item.current"] = "h-6 px-1 flex-row items-center"
  parts["breadcrumb.item.idle"] = "h-6 px-1 flex-row items-center rounded-sm bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection"
  parts["breadcrumb.label.current"] = "text-xs font-bold text-foreground"
  parts["breadcrumb.label.idle"] = "text-xs text-muted-foreground"
  // Pagination
  parts["pagination.row"] = "flex-row flex-wrap items-center gap-1"
  parts["pagination.gap"] = "w-4 items-center justify-center"
  parts["pagination.gapLabel"] = "text-xs text-muted-foreground"
  parts["pagination.root"] = "h-(--control-h-sm) min-w-7 px-2 flex-row items-center justify-center rounded-(--radius-control) bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection selected:bg-primary disabled:opacity-40"
  parts["pagination.label"] = "text-xs text-foreground selected:font-bold selected:text-primary-foreground disabled:text-muted-foreground"
  // Accordion (card-styled disclosure matching Studio Inspector Rail)
  parts["accordion.root"] = "w-full flex-col gap-2.5"
  parts["accordion.item"] = "w-full flex-col rounded-(--radius-card) border-(length:--border-w-card) border-border-soft bg-card [backdrop-filter:var(--surface-backdrop)] shadow-xs"
  parts["accordion.trigger"] = "w-full h-10 px-3.5 flex-row items-center justify-between bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring"
  parts["accordion.content"] = "w-full flex-col"
  parts["accordion.title"] = "text-xs font-semibold text-foreground"
  parts["accordion.mark"] = "text-xs font-mono font-bold text-muted-foreground"
  parts["accordion.body"] = "w-full flex-col gap-2.5 px-3.5 pb-3.5 pt-1 text-xs text-muted-foreground"
  // Toolbar & ToolButton
  parts["toolbar.strip"] = "w-full shrink-0 flex-col"
  parts["toolbar.root"] = "w-full h-9 shrink-0 flex-row items-center gap-2 px-3 bg-card"
  parts["toolbar.title"] = "text-sm font-semibold text-foreground"
  parts["toolbar.meta"] = "text-xs text-muted-foreground"
  parts["toolbar.spacer"] = "flex-1"
  parts["toolbar.rule"] = "w-full h-px shrink-0 bg-border"
  parts["toolbar.divider"] = "w-px h-[18px] shrink-0 bg-border"
  parts["tool.button"] = "h-6 px-2 flex-row items-center justify-center gap-1 rounded-[5px] corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection checked:bg-selection checked:hover:bg-selection disabled:opacity-40"
  parts["tool.buttonLabel"] = "text-xs text-foreground checked:font-bold checked:text-primary disabled:text-muted-foreground"
  // SegmentedControl & SearchField
  parts["segment.track"] = "h-[30px] p-[3px] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-continuous border-(length:--border-w-control) border-border-soft bg-panel"
  parts["segment.root"] = "h-6 px-2.5 flex-row items-center justify-center gap-1 rounded-sm corner-continuous bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring checked:bg-card selected:bg-card disabled:opacity-40 transition-colors duration-150"
  parts["segment.label"] = "text-xs text-muted-foreground checked:font-bold checked:text-foreground selected:font-bold selected:text-foreground"
  parts["segment.count"] = "text-xs text-muted-foreground"
  parts["search.row"] = "flex-1 h-(--control-h-sm) flex-row items-center gap-2 min-w-0"
  parts["search.count"] = "shrink-0 text-xs text-muted-foreground"
  // Native kit extras
  parts["otp.slot"] = "w-9 h-10 items-center justify-center rounded-(--radius-control) bg-field border-(length:--border-w-control) border-input text-center text-sm font-mono font-bold text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["calendar.root"] = "w-[264px] flex-col gap-2 p-3 rounded-(--radius-card) bg-card border-(length:--border-w-card) border-border"
  parts
}

///|
fn holt_kit_shadcn_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["card.root"] = "w-full flex-col gap-3 rounded-[6px] corner-round bg-card text-card-foreground border-(length:--border-w-card) border-border p-4 shadow-sm"
  let sh_btn_common = "inline-flex flex-row items-center justify-center gap-2 shrink-0 rounded-(--radius-control) corner-round focus-visible:ring-2 focus-visible:ring-ring disabled:opacity-50"
  let sh_btn_sizes : Array[(String, String)] = [
    ("sm", "h-(--control-h-sm) px-3"),
    ("md", "h-(--control-h-md) px-4"),
  ]
  let sh_btn_variants : Array[(String, String)] = [
    (
      "primary", "bg-primary text-primary-foreground border-0 shadow-(--shadow-control) hover:opacity-90 active:opacity-80",
    ),
    (
      "secondary", "bg-secondary text-secondary-foreground border border-border shadow-(--shadow-control) hover:bg-hover active:bg-selection",
    ),
    (
      "outline", "bg-background text-foreground border border-border hover:bg-hover active:bg-selection",
    ),
    ("ghost", "bg-transparent text-foreground border-0 hover:bg-hover"),
    (
      "danger", "bg-destructive text-destructive-foreground border-0 shadow-(--shadow-control) hover:opacity-90 active:opacity-80",
    ),
    (
      "destructive", "bg-destructive text-destructive-foreground border-0 shadow-(--shadow-control) hover:opacity-90 active:opacity-80",
    ),
  ]
  for bs in sh_btn_sizes {
    let (sk, sc) = bs
    for bv in sh_btn_variants {
      let (vk, vc) = bv
      parts["button.root.\{vk}.\{sk}"] = "\{sh_btn_common} \{sc} \{vc}"
    }
  }
  parts["button.root"] = parts["button.root.primary.md"]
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
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-border bg-card px-3.5 py-2.5"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-info bg-info-soft px-3.5 py-2.5"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-success bg-success-soft px-3.5 py-2.5"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-warning bg-warning-soft px-3.5 py-2.5"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-(--radius-panel) corner-round border-(length:--border-w-control) border-destructive bg-destructive-soft px-3.5 py-2.5"
  parts["field.single"] = "w-full h-9 px-3 justify-center rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["field.multi"] = "w-full h-[72px] px-3 py-2 rounded-(--radius-control) corner-round bg-field border-(length:--border-w-control) border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring"
  parts["segment.track"] = "h-[30px] p-[3px] shrink-0 flex-row items-center gap-1 rounded-(--radius-control) corner-round border-(length:--border-w-control) border-border bg-elevated"
  parts["segment.root"] = "h-6 px-2.5 flex-row items-center justify-center gap-1 rounded-sm corner-round bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring checked:bg-card selected:bg-card disabled:opacity-40 transition-colors duration-150"
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-(--radius-panel) corner-round bg-card [backdrop-filter:var(--surface-backdrop)] border border-border shadow-md transition-all duration-200"
  parts["menu.panel"] = "min-w-[160px] flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-card [backdrop-filter:var(--surface-backdrop)] border border-border shadow-md"
  parts["combobox.panel"] = "min-w-[200px] max-h-56 flex-col gap-0.5 p-1 rounded-(--radius-panel) corner-round bg-card [backdrop-filter:var(--surface-backdrop)] border border-border shadow-md"
  parts["toast.root"] = "w-full max-w-[360px] px-3 py-2 flex-col gap-1 rounded-(--radius-panel) corner-round bg-card [backdrop-filter:var(--surface-backdrop)] border border-border shadow-md"
  parts
}

///|
fn holt_kit_eightbit_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  parts["card.root"] = "p-6 rounded-none corner-square bg-card text-card-foreground border-(length:--border-w-card) border-border shadow-(--shadow-card) flex flex-col gap-5 min-w-0 font-mono"
  let eb_btn_common = "inline-flex flex-row items-center justify-center gap-2 shrink-0 rounded-none corner-square focus-visible:ring-2 focus-visible:ring-ring disabled:opacity-50 font-mono"
  let eb_btn_sizes : Array[(String, String, String)] = [
    ("sm", "h-7 px-3", "text-xs"),
    ("md", "h-9 px-4", "text-sm"),
    ("lg", "h-(--control-h-lg) px-6", "text-sm"),
  ]
  let eb_btn_variants : Array[(String, String, String)] = [
    (
      "primary", "border border-border bg-primary text-primary-foreground shadow-(--shadow-control) hover:opacity-90 active:opacity-75",
      "text-primary-foreground",
    ),
    (
      "secondary", "border-(length:--border-w-control) border-border bg-secondary text-secondary-foreground shadow-(--shadow-control) hover:bg-hover active:bg-selection",
      "text-secondary-foreground",
    ),
    (
      "outline", "border-(length:--border-w-control) border-border bg-background text-foreground shadow-(--shadow-control) hover:bg-hover active:bg-selection",
      "text-foreground",
    ),
    (
      "ghost", "border-0 bg-transparent text-foreground hover:bg-hover active:bg-selection",
      "text-foreground",
    ),
    (
      "danger", "border border-border bg-destructive text-destructive-foreground shadow-(--shadow-control) hover:opacity-90 active:opacity-75",
      "text-destructive-foreground",
    ),
    (
      "destructive", "border border-border bg-destructive text-destructive-foreground shadow-(--shadow-control) hover:opacity-90 active:opacity-75",
      "text-destructive-foreground",
    ),
  ]
  for bs in eb_btn_sizes {
    let (sk, sc, lsz) = bs
    for bv in eb_btn_variants {
      let (vk, vc, fg) = bv
      parts["button.root.\{vk}.\{sk}"] = "\{eb_btn_common} \{sc} \{vc}"
      let lbl = "\{lsz} font-bold \{fg} font-mono"
      parts["button.label.\{vk}.\{sk}"] = lbl
      if sk == "md" {
        parts["button.label.\{vk}"] = lbl
      }
    }
  }
  parts["button.root"] = parts["button.root.primary.md"]
  parts["button.label"] = parts["button.label.primary"]
  parts["badge.root.neutral"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square border border-border bg-secondary font-mono"
  parts["badge.root.secondary"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square border border-border bg-secondary font-mono"
  parts["badge.root.outline"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square border border-border bg-card font-mono"
  parts["badge.root.primary"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square bg-primary font-mono"
  parts["badge.root.accent"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square bg-primary font-mono"
  parts["badge.root.info"] = "h-6 px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-info font-mono"
  parts["badge.root.success"] = "h-6 px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-success font-mono"
  parts["badge.root.warning"] = "h-6 px-2.5 shrink-0 flex-row items-center justify-center rounded-none corner-square bg-warning font-mono"
  parts["badge.root.danger"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square bg-destructive font-mono"
  parts["badge.root.destructive"] = "inline-flex flex-row items-center justify-center gap-1.5 h-6 px-2.5 shrink-0 rounded-none corner-square bg-destructive font-mono"
  parts["badge.label.neutral"] = "text-xs font-semibold text-secondary-foreground font-mono"
  parts["badge.label.secondary"] = "text-xs font-semibold text-secondary-foreground font-mono"
  parts["badge.label.outline"] = "text-xs font-semibold text-foreground font-mono"
  parts["badge.label.primary"] = "text-xs font-bold text-primary-foreground font-mono"
  parts["badge.label.accent"] = "text-xs font-bold text-primary-foreground font-mono"
  parts["badge.label.info"] = "text-xs font-bold text-info-foreground font-mono"
  parts["badge.label.success"] = "text-xs font-bold text-success-foreground font-mono"
  parts["badge.label.warning"] = "text-xs font-bold text-warning-foreground font-mono"
  parts["badge.label.danger"] = "text-xs font-bold text-destructive-foreground font-mono"
  parts["badge.label.destructive"] = "text-xs font-bold text-destructive-foreground font-mono"
  parts["field.single"] = "w-full h-9 px-3 justify-center rounded-none corner-square bg-field border-2 border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring font-mono"
  parts["field.multi"] = "w-full h-[72px] px-3 py-2 rounded-none corner-square bg-field border-2 border-input text-sm text-foreground focus:border-primary focus:ring-1 focus:ring-ring font-mono"
  parts["breadcrumb.item.idle"] = "h-6 px-1 flex-row items-center rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection font-mono"
  parts["breadcrumb.label.current"] = "text-xs font-bold text-foreground font-mono"
  parts["breadcrumb.label.idle"] = "text-xs text-muted-foreground font-mono"
  parts["stepper.control"] = "rounded-none corner-square border-2 font-mono"
  parts["segment.track"] = "h-[30px] p-[3px] shrink-0 flex-row items-center gap-1 rounded-none corner-square border-2 border-border bg-panel font-mono"
  parts["segment.root"] = "h-6 px-2.5 flex-row items-center justify-center gap-1 rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring checked:bg-card selected:bg-card disabled:opacity-40 font-mono transition-colors duration-150"
  parts["segment.label"] = "text-xs font-mono text-muted-foreground checked:font-bold checked:text-foreground selected:font-bold selected:text-foreground"
  parts["popover.panel"] = "flex-col gap-2 p-3 rounded-none corner-square border-2 border-border bg-card shadow-(--shadow-card) font-mono transition-all duration-200"
  parts["menu.panel"] = "min-w-[160px] flex-col gap-0.5 p-1 rounded-none corner-square border-2 border-border bg-card shadow-(--shadow-card) font-mono"
  parts["combobox.panel"] = "min-w-[200px] max-h-56 flex-col gap-0.5 p-1 rounded-none corner-square border-2 border-border bg-card shadow-(--shadow-card) font-mono"
  parts["tooltip.panel"] = "px-2.5 py-1.5 flex-row items-center rounded-none corner-square bg-elevated border-2 border-border shadow-(--shadow-control) font-mono"
  parts["callout.neutral"] = "w-full flex-col gap-1 rounded-none corner-square border-2 border-border bg-card px-3.5 py-2.5 font-mono"
  parts["callout.info"] = "w-full flex-col gap-1 rounded-none corner-square border-2 border-info bg-info-soft px-3.5 py-2.5 font-mono"
  parts["callout.success"] = "w-full flex-col gap-1 rounded-none corner-square border-2 border-success bg-success-soft px-3.5 py-2.5 font-mono"
  parts["callout.warning"] = "w-full flex-col gap-1 rounded-none corner-square border-2 border-warning bg-warning-soft px-3.5 py-2.5 font-mono"
  parts["callout.danger"] = "w-full flex-col gap-1 rounded-none corner-square border-2 border-destructive bg-destructive-soft px-3.5 py-2.5 font-mono"
  parts["toolbar.root"] = "w-full h-9 shrink-0 flex-row items-center gap-2 px-3 bg-card font-mono"
  parts["tool.button"] = "h-6 px-2 flex-row items-center justify-center gap-1 rounded-none corner-square bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-selection checked:bg-selection checked:hover:bg-selection disabled:opacity-40 font-mono"
  parts["otp.slot"] = "w-9 h-10 items-center justify-center rounded-none corner-square bg-card border-2 border-border text-center text-sm font-mono font-bold text-foreground focus:border-primary"
  parts["calendar.root"] = "w-[264px] flex-col gap-2 p-3 rounded-none corner-square bg-card border-2 border-border shadow-(--shadow-card) font-mono"
  parts["tabs.track"] = "inline-flex flex-row items-center gap-1 p-1 rounded-none corner-square border-2 border-border-soft bg-panel font-mono"
  parts["tab.root"] = "h-8 px-3.5 flex-row items-center justify-center bg-transparent hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring active:bg-card selected:bg-card selected:shadow-xs disabled:opacity-40 rounded-none corner-square font-mono transition-colors duration-150"
  parts["tab.label"] = "text-xs font-medium text-muted-foreground selected:font-semibold selected:text-foreground font-mono"
  parts["dialog.panel"] = "w-full max-w-md p-6 rounded-none corner-square bg-popover text-popover-foreground border-2 border-border shadow-(--shadow-card) flex flex-col gap-4 font-mono transition-all duration-200"
  parts["sheet.panel"] = "flex-col gap-3 p-(--card-pad) bg-card rounded-none corner-square border-2 border-border shadow-(--shadow-card) font-mono transition-all duration-200"
  parts["toast.root"] = "w-full max-w-[360px] px-3 py-2 flex-col gap-1 rounded-none corner-square bg-card border-2 border-border shadow-(--shadow-card) font-mono"
  parts["kbd.root"] = "h-6 px-2 flex-row items-center justify-center rounded-none corner-square border-2 border-border bg-panel font-mono"
  parts["accordion.trigger"] = "w-full h-10 px-3.5 flex-row items-center justify-between rounded-none corner-square bg-elevated border-2 border-border hover:bg-hover focus-visible:ring-2 focus-visible:ring-ring font-mono"
  parts
}
