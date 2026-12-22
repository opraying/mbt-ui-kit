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
fn context_menu_setup(
  _env : KitEnv,
  props_of : () -> ContextMenuProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ContextMenuProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let popup = MenuPopup::new()
  let select = fn(
    item_id : String,
    source : @spec.ActionSource,
  ) -> Result[String, String] {
    let p = props_of()
    match find_menubar_action(p.items, item_id) {
      Some((true, _)) => Err("ContextMenu item is disabled: " + item_id)
      Some((false, cb)) => {
        popup.close()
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
      state=fn() { Map([("open", Json::boolean(popup.is_open()))]) },
      invoke=fn(action, payload, source) {
        match action {
          "open" => {
            popup.open("")
            Ok(Json::boolean(true))
          }
          "close" => {
            popup.close()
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
    let id = eff_testid(p.id, p.testid)
    let target = popup
      .listen(with_identity(@Ui.ViewBuilder::make("ui:vstack"), id), "", before=fn() {
        true
      })
      .prop_str("class", p.extra_class)
      .children([content_slot(p.content)])
    let kids = [target]
    if popup.target() is Some(_) {
      kids.push(
        popup.view_entries(
          p.items,
          id,
          fn(item_id) { ignore(select(item_id, @spec.ActionSource::User)) },
          design=Some(env.design()),
          palette=env.palette(),
        ),
      )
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
