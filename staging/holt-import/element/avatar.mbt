///|
/// `Avatar`: a person's picture, or a fallback (their initials, an icon)
/// while it loads, when it fails and when there is none, with no look
/// its own.
/// The picture is `src` (a URL, an `asset:/` URI, a `data:` URI; empty: no
/// image), shown in a native image part (`Element::image`) whose load
/// events reach the avatar, not the guest: the avatar owns the image's
/// state (`idle` without a source, `loading`, `loaded`, `error`)
/// reports each change as `status_change(status)`.
/// Parts, both as large as the avatar: the fallback (`fallbackClass`) with
/// the initials of `name` (`initialsClass`; `showInitials={false}` when slot
/// `fallback` holds the app's content instead), and the image part
/// (`imageClass`, absolutely placed over the avatar's box, covering it
/// unless the class sets an `object-*` fit: `Element::fit`); then the
/// children (a presence dot, a badge). The fallback shows unless the image
/// has loaded, and while the image loads only after `fallbackDelay` ms
/// (default 0: at once; past 2^31 - 1 ms: not while it loads), so an image
/// that loads quickly does not flash the fallback first. The image part
/// shows `data-loaded` once loaded (`opacity-0 data-loaded:opacity-100
/// transition-opacity` fades it in) and is hidden without a source. The
/// root is an image for screen readers labeled `accessibilityLabel`, else
/// `name`; an empty label makes it decorative (hidden from them). The parts
/// are not read apart.

///|
pub(all) struct AvatarProps {
  /// The picture (empty or unset: none).
  src : Prop[String?]
  name : Prop[String?]
  accessibility_label : Prop[String?]
  /// Milliseconds the fallback waits while the image loads.
  fallback_delay : Prop[Double]
  /// Show the initials of `name` in the fallback (default on).
  show_initials : Prop[Bool]
  image_class : Prop[Int32]
  fallback_class : Prop[Int32]
  initials_class : Prop[Int32]
}

///|
pub fn AvatarProps::default() -> AvatarProps {
  {
    src: Prop::value(None),
    name: Prop::value(None),
    accessibility_label: Prop::value(None),
    fallback_delay: Prop::value(0.0),
    show_initials: Prop::value(true),
    image_class: Prop::value(NO_STYLE),
    fallback_class: Prop::value(NO_STYLE),
    initials_class: Prop::value(NO_STYLE),
  }
}

///|
pub(all) struct Avatar {
  mark : Unit
}

///|
pub fn Avatar::new() -> Avatar {
  { mark: (), }
}

///|
/// The image states `status_change` reports.
const AVATAR_STATUS_TS : String = "\"idle\" | \"loading\" | \"loaded\" | \"error\""

///|
pub fn Avatar::component_spec() -> ComponentSpec {
  {
    name: "element::Avatar",
    js_name: "Avatar",
    props: [
      PropSpec::value("src", optional=true, ty=Text),
      PropSpec::value("name", optional=true, ty=Text),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("fallback_delay", optional=true, ty=Number),
      PropSpec::value("show_initials", optional=true, ty=Bool),
      PropSpec::value("image_class", optional=true, ty=StyleClass),
      PropSpec::value("fallback_class", optional=true, ty=StyleClass),
      PropSpec::value("initials_class", optional=true, ty=StyleClass),
      PropSpec::slot("fallback"),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("status_change", payload=Structured(ts=AVATAR_STATUS_TS)),
    ],
  }
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

///|
fn is_cased(c : Char) -> Bool {
  c.to_string().to_upper() != c.to_string().to_lower()
}

///|
/// Initials of `name`: the first letters of the first
/// two words, or the first two of a single word whose script has case (one
/// otherwise), upper-cased. `"Jason Lee"` → `"JL"`, `"huacnlee"` → `"HU"`.
pub fn avatar_initials(name : String) -> String {
  let words : Array[Array[Char]] = []
  let mut cur : Array[Char] = []
  for c in name {
    if is_space(c) {
      if cur.length() > 0 {
        words.push(cur)
        cur = []
      }
    } else {
      cur.push(c)
    }
  }
  if cur.length() > 0 {
    words.push(cur)
  }
  if words.length() == 0 {
    return ""
  }
  let out = StringBuilder()
  if words.length() >= 2 {
    out.write_char(words[0][0])
    out.write_char(words[1][0])
  } else {
    let w = words[0]
    let take = if is_cased(w[0]) { 2 } else { 1 }
    for i = 0; i < take && i < w.length(); i = i + 1 {
      out.write_char(w[i])
    }
  }
  out.to_string().to_upper()
}

///|
pub fn Avatar::view(props : AvatarProps, cx : Scope) -> Element {
  let g = cx.graph
  let label = () => {
    match props.accessibility_label.get() {
      Some(s) => s
      None =>
        match props.name.get() {
          Some(n) => n
          None => ""
        }
    }
  }
  // An empty URL is no image, as `<Image>`'s.
  let src = () => props.src.get().unwrap_or("")
  let status : @reactive.Signal[ImageLoad] = g.signal(
    if g.untrack(src) == "" {
      Idle
    } else {
      Loading
    },
  )
  // The status the app heard last.
  let reported = Ref(Idle)
  let set_status = (next : ImageLoad) => {
    ignore(status.set(next))
    if reported.val != next {
      reported.val = next
      // A new source reports from its prop's effect: routed, so it reaches
      // the app as a load event's does.
      cx.emit_routed(
        EmittedEvent::named_json("status_change", Json::string(next.name())),
      )
    }
  }
  let loaded = () => status.get() == Loaded
  // The delay holds the fallback back while the image loads; a status or
  // delay change re-runs this and drops the pending timer.
  let waited = g.signal(true)
  ignore(
    g.render_effect(() => {
      let ms = props.fallback_delay.get()
      let waiting = status.get() == Loading && ms > 0.0
      g.untrack(() => ignore(waited.set(!waiting)))
      if waiting && ms <= LONGEST_DELAY_MS {
        ignore(cx.set_timeout(ms, () => ignore(waited.set(true))))
      }
    }),
  )
  let shows_fallback = () => !loaded() && waited.get()
  let fallback = Element::new(cx)
    .style(() => props.fallback_class.get())
    .accessibility_hidden(() => true)
    .hidden(() => !shows_fallback())
    .child(
      Element::text_node(cx)
      .style(() => props.initials_class.get())
      .text(() => {
        if props.show_initials.get() {
          match props.name.get() {
            Some(n) => avatar_initials(n)
            None => ""
          }
        } else {
          ""
        }
      }),
    )
    .slot("fallback")
  // Its own load events drive the status: a new source loads from the start
  // (`Loading`, `Idle` without one), then loads or fails.
  let image = Element::image(cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .layout(@core.PROP_INSET_T, 0.0)
    .layout(@core.PROP_INSET_R, 0.0)
    .layout(@core.PROP_INSET_B, 0.0)
    .layout(@core.PROP_INSET_L, 0.0)
    // Covers the avatar's box unless `imageClass` sets an `object-*` fit.
    .fit(Cover)
    .style(() => props.image_class.get())
    .accessibility_hidden(() => true)
    .hidden(() => src() == "")
    .data("loaded", loaded)
    .on_load_state(set_status)
    .source(src)
  Element::new(cx)
  .role(@core.AX_ROLE_IMAGE)
  .accessibility_label(label)
  .accessibility_hidden(() => label().length() == 0)
  .value(() => Some(Bool(loaded())))
  .child(fallback)
  .child(image)
  .slot("children")
}

///|
pub fn Avatar::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Avatar::new())
}

///|
pub impl Component for Avatar with fn spec() -> ComponentSpec {
  Avatar::component_spec()
}

///|
pub impl Component for Avatar with fn view(props : Props, cx : Scope) -> Element {
  Avatar::view(
    {
      src: props.text_prop("src"),
      name: props.text_prop("name"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      fallback_delay: props.number_or_prop("fallback_delay", 0.0),
      show_initials: props.bool("show_initials", default=true),
      image_class: props.style_id("image_class"),
      fallback_class: props.style_id("fallback_class"),
      initials_class: props.style_id("initials_class"),
    },
    cx,
  )
}
