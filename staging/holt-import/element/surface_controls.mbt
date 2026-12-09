///|
/// Preset `ComponentSurface` constructors (`with_button`, `with_controls`).

///|
/// Empty surface with `Button` registered (export `Button`).
pub fn ComponentSurface::with_button() -> Result[ComponentSurface, String] {
  let surface = ComponentSurface::empty()
  match Button::register(surface.registry) {
    Err(e) => Err(e)
    Ok(_) => Ok(surface)
  }
}

///|
/// Empty surface with product controls: `Button`, `Checkbox`, `Switch`,
/// `Slider`, `Scroll`, `List`, text fields, `TextArea`, `Radio`, `Stepper`,
/// `ColorWell`, `DatePicker`, plus `Progress` / `Glass` / `Popover`, and the
/// kit long tail: `Toggle` / `ToggleGroup`, `Link`, `Separator`, `Badge`,
/// `Avatar`, `Collapsible`, `Accordion` / `AccordionItem`, `Tabs` / `Tab`,
/// `Radio` / `RadioGroup`, and the overlays: `Tooltip`, `Select`,
/// `Menu` / `MenuItem`, `Dialog`, `AlertDialog`
/// (`overlay.mbt`).
pub fn ComponentSurface::with_controls() -> Result[ComponentSurface, String] {
  let surface = ComponentSurface::empty()
  match Button::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Checkbox::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Switch::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Slider::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Scroll::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match List::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match TextField::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match SearchField::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match SecureField::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match TextArea::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Radio::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Stepper::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match ColorWell::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match DatePicker::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Progress::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Glass::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  match Popover::register(surface.registry) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  for
    reg in [
      Toggle::register,
      ToggleGroup::register,
      Link::register,
      Separator::register,
      Badge::register,
      Avatar::register,
      Collapsible::register,
      Accordion::register,
      AccordionItem::register,
      AccordionHeader::register,
      AccordionTrigger::register,
      AccordionPanel::register,
      Tabs::register,
      Tab::register,
      RadioGroup::register,
      Toast::register,
      ToastStack::register,
      Sheet::register,
      Tooltip::register,
      Select::register,
      Menu::register,
      MenuItem::register,
      ContextMenu::register,
      Submenu::register,
      Dialog::register,
      AlertDialog::register,
      NumberInput::register,
      OtpInput::register,
      Calendar::register,
      HoverCard::register,
      TimeField::register,
      Pagination::register,
      Carousel::register,
      Table::register,
      TableHeader::register,
      TableBody::register,
      TableFooter::register,
      TableRow::register,
      TableHead::register,
      TableCell::register,
      TableCaption::register,
      Combobox::register,
      Tree::register,
      Toolbar::register,
      ToolbarGroup::register,
      Scrollbar::register,
      Command::register,
      Resizable::register,
      AvatarGroup::register,
      ColorField::register,
    ] {
    match reg(surface.registry) {
      Err(e) => return Err(e)
      Ok(_) => ()
    }
  }
  Ok(surface)
}
