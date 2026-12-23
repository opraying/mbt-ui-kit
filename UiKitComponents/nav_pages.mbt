///|
/// Pages that lie on each other: the last of `pages` is seen. A new one comes in
/// from the right over the page before it, one that is gone leaves the same way.
/// The pages below stay as they are, with what was typed and how far they were
/// scrolled.
///
/// Two fingers moved to the right on a trackpad take the page along (where the
/// system allows swipes between pages); let go far enough, or with a flick, it
/// is `on_back`, which has to take the last key out of `pages`.
///
/// `pages` and `page` are read again when a signal they use changes; `page` also
/// for a page that is just leaving.
pub fn[Msg, R] nav_pages(
  pages~ : () -> Array[String],
  page~ : (String) -> @Ui.ViewNode[Msg, R],
  on_back~ : () -> Unit,
  rtl~ : Bool = false,
  class~ : String = "",
  testid~ : String = "",
  key~ : String = "nav-pages",
) -> @Ui.ViewNode[Msg, R] {
  @Ui.reactive_scoped(key~, fn() {
    let width = Ref(0.0)
    // The page the fingers took along, and how far.
    let pull : @Reactive.Signal[(String, Double)] = @Ui.owned_signal(("", 0.0))
    // Counts pages let go; zero once they lie still.
    let released = @Ui.owned_signal(0)
    let still = @Ui.owned_signal(0)
    let shown : Ref[Array[String]] = Ref([])
    let change : Ref[PageChange] = Ref(Nothing)
    let changes = Ref(0)
    // Right to left everything goes the other way.
    let (away, toward, sign) = if rtl {
      ("-translate-x-", "translate-x-", -1.0)
    } else {
      ("translate-x-", "-translate-x-", 1.0)
    }
    let taken = fn(raw : String) {
      (sign * pan_sideways(raw).0).clamp(min=0.0, max=width.val)
    }
    let part = fn(name : String) {
      @skin.part_class(@skin.default_design(), name)
    }
    @Ui.reactive_dyn(key="pages", fn() {
      ignore(still.get())
      let now = pages()
      if !shown.val.is_empty() && shown.val.last() != now.last() {
        changes.val += 1
        change.val = match (shown.val.last(), now.last()) {
          (Some(old), Some(_)) if now.contains(old) => Came
          (Some(old), Some(next)) if shown.val.contains(next) => Left(old)
          _ => Nothing
        }
      }
      shown.val = now
      let moved = change.val
      let serial = changes.val
      let gliding = fn() { !(moved is Nothing) || released.get() > 0 }
      let layer = fn(name : String, place : PagePlace) {
        let on_top = place is Top
        @Ui.ViewBuilder::make("ui:vstack")
        .key("page:" + name)
        .attr("data-slot", "nav-page")
        .attr("aria-hidden", (!on_top).to_string())
        .dyn_attr("ui_prop:class", fn() {
          let glides = gliding()
          let (pulled, by) = pull.get()
          let base = part(if glides { "nav.pageGliding" } else { "nav.page" })
          base +
          (match place {
            Top if by > 0.0 && pulled == name =>
              " shadow-xl \{away}[\{by.round().to_int()}px]"
            Top if moved is Came => {
              // Native hosts take points here, no share of the width.
              let from = if width.val > 0.0 {
                "[\{width.val.round().to_int()}px]"
              } else {
                "full"
              }
              " shadow-xl starting:\{away}\{from}"
            }
            Top => ""
            Leaving => " shadow-xl \{away}full pointer-events-none"
            Under if by > 0.0 && now.last() == Some(pulled) => {
              let rest = 0.3 * (width.val - by).max(0.0)
              " \{toward}[\{rest.round().to_int()}px]"
            }
            Under if glides => " \{toward}[30%]"
            Under | Buried => " \{toward}[30%] invisible"
          })
        })
        .children([@Ui.reactive_dyn(key="body", fn() { page(name) })])
      }
      let layers = now.mapi(fn(i, name) {
        layer(
          name,
          if i == now.length() - 1 {
            Top
          } else if i == now.length() - 2 {
            Under
          } else {
            Buried
          },
        )
      })
      if moved is Left(old) && !now.contains(old) {
        layers.push(layer(old, Leaving))
      }
      let top = now.last().unwrap_or("")
      let let_go = fn(back : Bool) {
        if back {
          on_back()
        }
        // A page that leaves goes on from where it is; any other goes back.
        if pages().last() == Some(top) {
          @Reactive.batch(fn() {
            ignore(released.update(fn(n) { n + 1 }))
            ignore(pull.set(("", 0.0)))
          })
        }
      }
      @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:vstack"),
        testid,
        None,
        None,
      )
      .attr("data-slot", "nav-pages")
      .prop_str("class", part("nav.pages") + " " + class)
      .prop_str("pan_swipe", if now.length() > 1 { "pages" } else { "" })
      .dyn_attr("ui_prop:elapse_ms", fn() {
        // Another value starts the time again.
        (if gliding() {
          NAV_PAGE_MS + ((serial + released.get()) % 2).to_double()
        } else {
          0.0
        }).to_string()
      })
      .on_ex("elapse", fn(_) {
        let change_ended = !(change.val is Nothing)
        change.val = Nothing
        @Reactive.batch(fn() {
          ignore(released.set(0))
          if change_ended {
            ignore(pull.set(("", 0.0)))
          }
          ignore(still.update(fn(n) { n + 1 }))
        })
        None
      })
      .on_ex("layout", fn(ev) {
        if parse_size(ev.value()) is Some((w, _)) {
          width.val = w
        }
        None
      })
      .on_ex("pan_start", fn(ev) {
        ignore(released.set(0))
        ignore(pull.set((top, taken(ev.value()))))
        None
      })
      .on_ex("pan_move", fn(ev) {
        ignore(pull.set((top, taken(ev.value()))))
        None
      })
      .on_ex("pan_end", fn(ev) {
        let (dx, vx) = pan_sideways(ev.value())
        // Where it would be a fifth of a second later.
        let_go(sign * dx > 0.0 && sign * (dx + vx * 200.0) >= width.val / 2.0)
        None
      })
      .on_ex("pan_cancel", fn(_) {
        let_go(false)
        None
      })
      .children(layers)
    })
  })
}

///|
/// A little longer than `nav.pageGliding` takes.
const NAV_PAGE_MS : Double = 320.0

///|
priv enum PageChange {
  Nothing
  Came
  Left(String)
}

///|
priv enum PagePlace {
  Top
  Under
  Buried
  Leaving
}

///|
/// Way and speed (points per millisecond) of a drag, sideways.
fn pan_sideways(raw : String) -> (Double, Double) {
  let parts = raw.split(",").to_array()
  let num = fn(i : Int32) {
    guard parts.get(i) is Some(s) else { return 0.0 }
    @string.parse_double(s) catch {
      _ => 0.0
    }
  }
  (num(4), num(6))
}
