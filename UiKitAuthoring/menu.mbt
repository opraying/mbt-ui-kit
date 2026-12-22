///|
pub(all) struct MenuProps {
  items : Array[@behaviors.MenuEntry]
  open : @Ui.Bind[Bool]?
  initial : Bool
  highlighted : String
  on_select : ((String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let menu_props_key : @Ui.SlotKey[MenuProps] = @Ui.SlotKey::new()

///|
fn menu_props_eq(a : MenuProps, b : MenuProps) -> Bool {
  same_menu_entries(a.items, b.items) &&
  same_bind(a.open, b.open) &&
  a.initial == b.initial &&
  a.highlighted == b.highlighted &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn menu_setup(
  _env : KitEnv,
  props_of : () -> MenuProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, MenuProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  let start = fn() -> Array[Int32] {
    let p = props_of()
    match p.items.filter_map(menu_entry_id).search(p.highlighted) {
      Some(i) => [i]
      None => []
    }
  }
  let path : @Reactive.Signal[Array[Int32]] = graph.signal(start())
  let under = Ref("")
  let typed = TypeSelect::new()
  let close = fn() {
    under.val = ""
    ignore(path.set(start()))
    ignore(bound(props_of().open, internal).set(false))
  }
  let select = fn(item_id : String) -> Result[String, String] {
    let p = props_of()
    match find_menubar_action(p.items, item_id) {
      Some((true, _)) => Err("Menu item is disabled: " + item_id)
      Some((false, cb)) => {
        close()
        cb()
        match p.on_select {
          Some(f) => f(item_id)
          None => ()
        }
        Ok(item_id)
      }
      None => Err("unknown Menu item: " + item_id)
    }
  }
  registrar.register(
    AgentHooks::new(
      state=fn() {
        Map([("open", Json::boolean(bound(props_of().open, internal).peek()))])
      },
      invoke=fn(action, payload, _source) {
        match action {
          "close" => {
            close()
            Ok(Json::null())
          }
          "select" =>
            match payload {
              String(item_id) =>
                match select(item_id) {
                  Ok(s) => Ok(Json::string(s))
                  Err(msg) => InvalidAction(msg)
                }
              _ => InvalidAction("select expects a string item id payload")
            }
          _ => InvalidAction("unsupported Menu action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    if !bound(p.open, internal).get() {
      return @Ui.ViewNode::empty()
    }
    let id = eff_testid(p.id, p.testid)
    let menu : OpenMenu = {
      design: Some(env.design()),
      palette: env.palette(),
      items: p.items,
      prefix: id,
      path,
      under,
      typed,
      close,
      on_item: fn(item_id) { ignore(select(item_id)) },
      on_side: fn(_) { () },
    }
    menu.render(p.items, 0, id, testid=id, class=p.extra_class)
  }
}

///|
pub fn menu_def() -> ComponentDef[MenuProps] {
  define_component_with_key(
    @spec.menu_spec(),
    menu_setup,
    menu_props_key,
    props_eq=menu_props_eq,
  )
}

///|
/// The panel of a menu, usually the content of a `popover(bare=true)`. Items nest
/// through `Item(children=...)`. Picking one closes it (`open` turns false).
pub fn[Msg, R] menu(
  items~ : Array[@spec.Item] = [],
  open? : @Ui.Bind[Bool],
  initial~ : Bool = true,
  highlighted~ : String = "",
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-menu" } else { testid }
  let props : MenuProps = {
    items: menu_entries_of_items(items),
    open,
    initial,
    highlighted,
    on_select,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("Menu", menu_props_key, props, key?)
}
