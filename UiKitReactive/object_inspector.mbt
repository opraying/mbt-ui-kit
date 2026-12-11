///|
#derive(Eq, Debug)
pub(all) enum CodeTone {
  Plain
  Keyword
  Literal
  Str
  Num
  Comment
  TypeName
  Punctuation
}

///|
/// Portable themed `object_inspector` widget built over `@UiKitBehaviors.{ObjectValue,ObjectRow,object_rows}`
/// and `@components.CodeTone` (`holt/ui/components`).

///|
/// Map a `@UiKitBehaviors.ValueKind` to its semantic `CodeTone`.
pub fn value_kind_tone(kind : @UiKitBehaviors.ValueKind) -> CodeTone {
  match kind {
    StrKind => Str
    NumKind => Num
    BoolKind | NullKind => Literal
    ArrKind | ObjKind | LazyKind => Plain
  }
}

///|
/// Resolve a display color for a `CodeTone` against `palette`.
pub fn code_tone_color(
  tone : CodeTone,
  pal : @UiKitSkinCore.SemanticPalette,
) -> UInt32 {
  match tone {
    Keyword => pal.accent
    Literal => 0x38bdf8U
    Str => pal.success
    Num => 0xf59e0bU
    Comment => pal.muted
    TypeName => pal.accent
    Punctuation | Plain => pal.label
  }
}

///|
/// Render an interactive expandable, filterable `object_inspector` widget with
/// `CodeTone` value highlighting, `[Circular]` protection, pagination, and path copy.
pub fn[Msg, R] object_inspector(
  value : @UiKitBehaviors.ObjectValue,
  expanded : @Reactive.Signal[Array[String]],
  query~ : String = "",
  limit~ : Int32 = 200,
  hide_root~ : Bool = false,
  on_copy_path~ : (String) -> Unit = fn(_) { () },
  on_load_lazy~ : (String) -> Unit = fn(_) { () },
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  id~ : String = "kit-object-inspector",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_palette(palette)
  let list_node = reactive_dyn(key="obj-insp-" + id, fn() {
    let exp_map : Map[String, Bool] = Map([])
    for p in expanded.get() {
      exp_map.set(p, true)
    }
    let rows = @UiKitBehaviors.object_rows(
      value,
      exp_map,
      limit~,
      hide_root~,
      query~,
    )
    let row_nodes : Array[@Ui.ViewNode[Msg, R]] = []
    for r in rows {
      let indent = (r.depth * 14).to_double()
      let chevron = if r.expandable {
        if r.expanded {
          "▾ "
        } else {
          "▸ "
        }
      } else {
        "  "
      }
      let val_color = if r.is_circular {
        pal.danger
      } else if r.loading || r.more_count > 0 {
        pal.muted
      } else {
        code_tone_color(value_kind_tone(r.kind), pal)
      }
      let rpath = r.path
      let copy_btn = if !r.loading && r.more_count == 0 {
        styled_button(
          "Copy",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() {
            on_copy_path(@UiKitBehaviors.copy_object_path(r))
          }),
        )
      } else {
        @Ui.ViewNode::empty()
      }
      row_nodes.push(
        comp_row(
          id="\{id}-row-\{rpath}",
          class="w-full px-2 py-1 rounded items-center justify-between gap-2",
          bg=Some(pal.surface),
          children=[
            comp_pressable(
              class="flex-1 flex-row items-center gap-1",
              disabled=!r.expandable,
              on_click=if r.expandable {
                Some(fn() {
                  let next = expanded.peek().copy()
                  if next.contains(rpath) {
                    next.retain(fn(x) { x != rpath })
                  } else {
                    next.push(rpath)
                  }
                  ignore(expanded.set(next))
                  if r.loading {
                    on_load_lazy(rpath)
                  }
                })
              } else {
                None
              },
              children=[
                comp_box(width=Some(indent)),
                comp_text(
                  chevron,
                  class="text-[12px] font-mono",
                  color=Some(pal.muted),
                ),
                if r.key != "" {
                  comp_text(
                    r.key + ": ",
                    class="text-[12px] font-mono font-bold",
                    color=Some(pal.accent),
                  )
                } else {
                  @Ui.ViewNode::empty()
                },
                comp_text(
                  r.preview,
                  class="text-[12px] font-mono truncate",
                  color=Some(val_color),
                ),
              ],
            ),
            copy_btn,
          ],
        ),
      )
    }
    comp_col(class="w-full gap-0.5", children=row_nodes)
  })
  comp_scroll(
    id~,
    class="w-full max-h-72 p-2 rounded-lg gap-0.5",
    bg=Some(pal.panel),
    children=[list_node],
  )
}
