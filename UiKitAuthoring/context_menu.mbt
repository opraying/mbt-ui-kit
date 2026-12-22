///|
pub(all) struct ContextMenuProps {
  items : Array[@behaviors.MenuEntry]
  content : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]
  on_select : ((String, @spec.ActionSource) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let context_menu_props_key : @Ui.SlotKey[ContextMenuProps] = @Ui.SlotKey::new()

///|
fn context_menu_props_eq(a : ContextMenuProps, b : ContextMenuProps) -> Bool {
  same_menu_entries(a.items, b.items) &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// The point a host reports with `contextmenu` ("x,y"). `None` on a host that
/// reports none: the menu then opens below the content.
fn context_point(value : String) -> (Double, Double)? {
  let parts = value.split(",").map(fn(s) { s.to_owned() }).collect()
  guard parts is [x, y] else { return None }
  Some((@string.parse_double(x), @string.parse_double(y))) catch {
    _ => None
  }
}

///|
fn context_menu_setup(
  _env : KitEnv,
  props_of : () -> ContextMenuProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ContextMenuProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  // How many times it was opened (0 = closed now); each opening is a new popover.
  let shown : @Reactive.Signal[Int32] = graph.signal(0)
  let count = Ref((0 : Int32))
  let point : Ref[(Double, Double)?] = Ref(None)
  let path : @Reactive.Signal[Array[Int32]] = graph.signal([])
  let under = Ref("")
  let close = fn() {
    ignore(path.set([]))
    ignore(shown.set(0))
  }
  let open_at = fn(at : (Double, Double)?) {
    point.val = at
    under.val = ""
    count.val += 1
    ignore(path.set([]))
    ignore(shown.set(count.val))
  }
  let select = fn(
    item_id : String,
    source : @spec.ActionSource,
  ) -> Result[String, String] {
    let p = props_of()
    match find_menubar_action(p.items, item_id) {
      Some((true, _)) => Err("ContextMenu item is disabled: " + item_id)
      Some((false, cb)) => {
        close()
        cb()
        match p.on_select {
          Some(f) => f(item_id, source)
          None => ()
        }
        Ok(item_id)
      }
      None => Err("unknown ContextMenu item: " + item_id)
    }
  }
  registrar.register(
    AgentHooks::new(
      state=fn() { Map([("open", Json::boolean(shown.peek() > 0))]) },
      invoke=fn(action, payload, source) {
        match action {
          "open" => {
            open_at(None)
            Ok(Json::boolean(true))
          }
          "close" => {
            close()
            Ok(Json::boolean(false))
          }
          "select" =>
            match payload {
              String(item_id) =>
                match select(item_id, source) {
                  Ok(s) => Ok(Json::string(s))
                  Err(msg) => InvalidAction(msg)
                }
              _ => InvalidAction("select expects a string item id payload")
            }
          _ => InvalidAction("unsupported ContextMenu action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let id = eff_testid(p.id, p.testid)
    let now = shown.get()
    let target = with_identity(@Ui.ViewBuilder::make("ui:vstack"), id)
      .prop_str("class", p.extra_class)
      .on_ex("contextmenu", fn(ev) {
        ev.mark_default_prevented()
        ev.stop_propagation()
        open_at(context_point(ev.value()))
        None
      })
      .children([content_slot(p.content)])
    let kids = [target]
    if now > 0 {
      let menu : OpenMenu = {
        design,
        chevron: env.palette().muted,
        items: p.items,
        prefix: id,
        path,
        under,
        close,
        on_item: fn(item_id) {
          ignore(select(item_id, @spec.ActionSource::User))
        },
        on_side: fn(_) { () },
      }
      let mut overlay = @Ui.ViewBuilder::make("ui:popover")
        .key("\{id}-overlay-\{now}")
        .attr("id", "\{id}-overlay")
        .attr("data-testid", "\{id}-overlay")
        .prop_str("testid", "\{id}-overlay")
        .prop_bool("open", true)
        .prop_str("placement", "bottom")
        .prop_str("align", "start")
        .prop_num("offset", 0.0)
        .on_ex("dismiss", fn(_) {
          if shown.peek() == now {
            close()
          }
          None
        })
        .on_ex("keydown", fn(ev) {
          if ev.key() == "Escape" {
            close()
          }
          None
        })
      if point.val is Some((x, y)) {
        overlay = overlay.prop_num("anchor_x", x).prop_num("anchor_y", y)
      }
      kids.push(overlay.children([menu.render(p.items, 0, id)]))
    }
    comp_col(children=kids)
  }
}

///|
pub fn context_menu_def() -> ComponentDef[ContextMenuProps] {
  define_component_with_key(
    @spec.context_menu_spec(),
    context_menu_setup,
    context_menu_props_key,
    props_eq=context_menu_props_eq,
  )
}

///|
/// `content` with a menu on its secondary click (right button, or Control and a
/// click), opened where the pointer is. Items nest through `Item(children=...)`.
pub fn[Msg, R] context_menu(
  content~ : @Ui.ViewNode[Msg, R],
  items~ : Array[@spec.Item] = [],
  on_select? : (String, @spec.ActionSource) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-context-menu" } else { testid }
  let props : ContextMenuProps = {
    items: menu_entries_of_items(items),
    content: pack_content(content),
    on_select,
    extra_class: class,
    id,
    testid,
  }
  mount_registered(
    "ContextMenu",
    context_menu_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}
