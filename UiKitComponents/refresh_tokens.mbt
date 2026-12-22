///|
/// `PullToRefresh` and `TokenInput` (§6.6 gaps).

///|
fn render_pull_to_refresh(c : BagCtx) -> KitNode {
  let refreshing = c.state_bool("refreshing")
  let disabled = c.bool("disabled")
  let title = c.str("title")
  let indicator = c.str("indicator", default="auto")
  // Native hosts render `ui:refresh_control` themselves; the DOM host has
  // no indicator, so web gets an inline status row by default.
  let inline = indicator == "inline" || (indicator == "auto" && is_web_target())
  let kids : Array[KitNode] = []
  if !disabled {
    let mut rc = @Ui.ViewBuilder::make("ui:refresh_control")
      .attr("data-slot", "ptr-control")
      .prop_bool("checked", refreshing)
    if title != "" {
      rc = rc.prop_str("title", title)
    }
    match c.testid() {
      Some(t) =>
        rc = rc
          .attr("data-testid", "\{t}-control")
          .prop_str("testid", "\{t}-control")
      None => ()
    }
    rc = rc.on_ex("refresh", fn(_) {
      if !c.state_bool("refreshing") {
        c.commit("refreshing", Bool(true), "refresh", [])
      }
      None
    })
    kids.push(rc.to_node())
  }
  if inline && refreshing {
    let label = if title == "" { "Refreshing…" } else { title }
    let status_cls = @skin.part_class(
      c.design,
      "ptr.status",
      extra="starting:opacity-0 transition-opacity duration-200",
    )
    kids.push(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "ptr-status")
      .attr("role", "status")
      .attr("aria-live", "polite")
      .class_name(status_cls)
      .prop_str("class", status_cls)
      .children([part_label(c, "ptr-status-label", "ptr.status.label", label)]),
    )
  }
  kids.push(
    part_box(c, "ui:vstack", "ptr-content", "ptr.content", [
      c.slot_or_empty("default"),
    ]),
  )
  let root_cls = @skin.part_class(c.design, "ptr.root", extra=c.extra_class())
  let mut root = @Ui.ViewBuilder::make("ui:scroll")
    .attr("data-slot", "ptr-root")
    .attr("role", "region")
    .class_name(root_cls)
    .prop_str("class", root_cls)
  if refreshing {
    root = root.attr("aria-busy", "true").attr("data-state", "busy")
  }
  with_bag_testid(root, c).children(kids)
}

///|
fn render_token_input(c : BagCtx) -> KitNode {
  let disabled = c.bool("disabled")
  // `tokens` and the draft `value` are state (spec v11 §0.3): bound by
  // the caller or kept per instance. Handlers read them at event time.
  let tokens = c.state_str_array("tokens")
  let draft = c.state_str("value")
  let add_pieces = fn(pieces : Array[String], rest : String) {
    let next = c.state_str_array("tokens")
    let added : Array[String] = []
    for p in pieces {
      let t = p.trim().to_owned()
      if t != "" && !next.contains(t) {
        next.push(t)
        added.push(t)
      }
    }
    c.set_state("tokens", @UiKitAuthoring.encode_str_array(next))
    c.set_state("value", Str(rest))
    for t in added {
      c.emit("add", [Str(t)])
    }
  }
  let remove_token = fn(t : String) {
    let cur = c.state_str_array("tokens")
    guard cur.contains(t) else { return }
    c.set_state(
      "tokens",
      @UiKitAuthoring.encode_str_array(cur.filter(fn(x) { x != t })),
    )
    c.emit("remove", [Str(t)])
  }
  let tid = c.testid()
  let kids : Array[KitNode] = []
  for i, t in tokens {
    let x_cls = @skin.part_class(c.design, "tokeninput.remove")
    let mut x = @Ui.ViewBuilder::make("ui:row_button")
      .attr("data-slot", "tokeninput-remove")
      .attr("role", "button")
      .attr("aria-label", "Remove \{t}")
      .class_name(x_cls)
      .prop_str("class", x_cls)
    match tid {
      Some(p) =>
        x = x
          .attr("data-testid", "\{p}-remove-\{i}")
          .prop_str("testid", "\{p}-remove-\{i}")
      None => ()
    }
    x = if disabled {
      x.bool_attr("disabled", true).prop_bool("disabled", true)
    } else {
      x.on_ex("click", fn(_) {
        remove_token(t)
        None
      })
    }
    kids.push(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "tokeninput-token")
      .class_name(@skin.part_class(c.design, "tokeninput.token"))
      .prop_str("class", @skin.part_class(c.design, "tokeninput.token"))
      .key("token-\{t}")
      .children([
        part_label(c, "tokeninput-label", "tokeninput.token.label", t),
        x.children([
          @UiKitAuthoring.glyph_view(Cross, color=c.palette().muted, size=12),
        ]),
      ]),
    )
  }
  let field_cls = @skin.part_class(c.design, "tokeninput.field")
  let mut field = @Ui.ViewBuilder::make("ui:text_field")
    .attr("data-slot", "tokeninput-field")
    .attr("role", "textbox")
    .class_name(field_cls)
    .prop_str("class", field_cls)
    .attr("value", draft)
    .prop_str("value", draft)
  let placeholder = c.str("placeholder")
  if placeholder != "" && tokens.is_empty() {
    field = field
      .attr("placeholder", placeholder)
      .prop_str("placeholder", placeholder)
  }
  match tid {
    Some(p) =>
      field = field
        .attr("data-testid", "\{p}-field")
        .prop_str("testid", "\{p}-field")
    None => ()
  }
  if disabled {
    field = field.bool_attr("disabled", true).prop_bool("disabled", true)
  } else {
    field = field
      .on_input(fn(val) {
        if val.contains(",") {
          let parts : Array[String] = val
            .split(",")
            .map(fn(s) { s.to_owned() })
            .collect()
          let rest = parts.pop().unwrap_or("")
          add_pieces(parts, rest)
        } else {
          c.set_state("value", Str(val), render=false)
          c.emit("input", [Str(val)])
        }
        c.inert()
      })
      .on_ex("keydown", fn(ev) {
        match ev.key() {
          "Enter" => {
            let d = c.state_str("value")
            if d.trim() != "" {
              add_pieces([d], "")
            }
          }
          "Backspace" =>
            if c.state_str("value") == "" {
              let cur = c.state_str_array("tokens")
              match cur.last() {
                Some(last) => remove_token(last)
                None => ()
              }
            }
          _ => ()
        }
        None
      })
  }
  kids.push(field.to_node())
  let root_cls = @skin.part_class(
    c.design,
    "tokeninput.root",
    extra=if disabled {
      "opacity-40 \{c.extra_class()}".trim().to_owned()
    } else {
      c.extra_class()
    },
  )
  let mut root = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "tokeninput-root")
    .attr("role", "group")
    .class_name(root_cls)
    .prop_str("class", root_cls)
  if disabled {
    root = root.attr("aria-disabled", "true")
  }
  with_bag_testid(root, c).children(kids)
}
