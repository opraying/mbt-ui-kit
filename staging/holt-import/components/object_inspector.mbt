///|
/// Portable themed `object_inspector` widget built over `@state.{ObjectValue,ObjectRow,object_rows}`
/// and `@components.CodeTone` (`native+js`, acyclic DAG: `app/kit` never imports `app/devtools`).

///|
/// Map a `@state.ValueKind` to its semantic `CodeTone`.
pub fn value_kind_tone(kind : @state.ValueKind) -> CodeTone {
  match kind {
    StrKind => Str
    NumKind => Num
    BoolKind | NullKind => Literal
    ArrKind | ObjKind | LazyKind => Plain
  }
}

///|
/// Resolve a display color for a `CodeTone` against `palette`.
pub fn code_tone_color(tone : CodeTone, pal : @theme.SemanticPalette) -> UInt32 {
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
pub fn object_inspector(
  value : @state.ObjectValue,
  expanded : @view.Signal[Array[String]],
  query~ : String = "",
  limit~ : Int32 = 200,
  hide_root~ : Bool = false,
  on_copy_path~ : (String) -> Unit = fn(_) { () },
  on_load_lazy~ : (String) -> Unit = fn(_) { () },
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-object-inspector",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let rows_fn = fn() {
    let exp_map : Map[String, Bool] = Map([])
    for p in expanded.get() {
      exp_map.set(p, true)
    }
    @state.object_rows(value, exp_map, limit~, hide_root~, query~)
  }
  @view.scroll(id~, class="w-full max-h-72 p-2 rounded-lg gap-0.5", children=[
    @view.for_each(rows_fn, key=fn(r) { r.path }, render=fn(r, _idx) {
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
      @view.row(
        id="\{id}-row-\{r.path}",
        class="w-full px-2 py-1 rounded items-center justify-between gap-2",
        children=[
          @view.pressable(
            class="flex-1 flex-row items-center gap-1",
            on_click=if r.expandable {
              Some(fn() {
                expanded.update(fn(prev) {
                  let next = prev.copy()
                  if next.contains(r.path) {
                    next.retain(fn(x) { x != r.path })
                  } else {
                    next.push(r.path)
                  }
                  next
                })
                if r.loading {
                  on_load_lazy(r.path)
                }
              })
            } else {
              None
            },
            children=[
              @view.view().w(indent),
              @view.text(chevron, class="text-[12] font-mono").text_color(
                pal.muted,
              ),
              if r.key != "" {
                @view.text(r.key + ": ", class="text-[12] font-mono font-bold").text_color(
                  pal.accent,
                )
              } else {
                @view.view()
              },
              @view.text(r.preview, class="text-[12] font-mono truncate").text_color(
                val_color,
              ),
            ],
          ),
          if !r.loading && r.more_count == 0 {
            kit_button(
              "Copy",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() { on_copy_path(@state.copy_object_path(r)) }),
            )
          } else {
            @view.view()
          },
        ],
      ).bg(pal.surface)
    }),
  ]).bg(pal.panel)
}
