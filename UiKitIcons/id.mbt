// Written by scripts/icons/generate.mjs. Do not edit; change icons.json.

///|
/// The line icons of the kit, by what they show.
#derive(Eq, Hash, Debug)
pub(all) enum IconId {
  // UI & actions
  Check
  X
  Plus
  Minus
  Search
  Filter
  Settings
  Sliders
  Menu
  MoreHorizontal
  MoreVertical
  Trash
  Edit
  Copy
  Clipboard
  CheckCheck
  Save
  Download
  Upload
  Share
  ExternalLink
  Refresh
  RotateCcw
  RotateCw
  Undo
  Redo
  Lock
  Unlock
  Eye
  EyeOff
  Bell
  Bookmark
  Star
  Heart
  Pin
  Tag
  Flag
  Home
  User
  Users
  // Arrows & chevrons
  ArrowUp
  ArrowDown
  ArrowLeft
  ArrowRight
  ChevronUp
  ChevronDown
  ChevronLeft
  ChevronRight
  ChevronsUpDown
  CornerDownLeft
  // Files, folders & IDE
  File
  FileText
  FileCode
  FilePlus
  Folder
  FolderOpen
  FolderPlus
  Code
  Terminal
  GitBranch
  GitCommit
  GitMerge
  GitPullRequest
  Bug
  Cpu
  Database
  Layers
  Layout
  Sidebar
  PanelLeft
  PanelRight
  PanelBottom
  Columns
  Maximize
  Minimize
  Command
  // Media, status & devtools
  Play
  Pause
  StopSquare
  SkipBack
  SkipForward
  Volume2
  VolumeX
  Image
  Video
  Mic
  Info
  AlertCircle
  AlertTriangle
  HelpCircle
  CheckCircle
  XCircle
  Loader
  Sparkles
  Sun
  Moon
  Zap
  Clock
  Calendar
  Palette
  Pipette
  // Mail, people & places
  Mail
  Inbox
  Send
  Archive
  Paperclip
  Link
  AtSign
  MessageCircle
  MessageSquare
  Phone
  Globe
  MapPin
  Map
  UserPlus
  LogIn
  LogOut
  ThumbsUp
  Smile
  // Devices & system
  Wifi
  WifiOff
  Bluetooth
  Battery
  BatteryCharging
  Power
  Monitor
  Laptop
  Smartphone
  Keyboard
  Mouse
  Printer
  HardDrive
  Server
  Cloud
  Camera
  Headphones
  Music
  Key
  Shield
  Fingerprint
  // Text & layout
  Bold
  Italic
  Underline
  Strikethrough
  Type
  Heading
  Quote
  List
  ListOrdered
  ListChecks
  AlignLeft
  AlignCenter
  AlignRight
  Table
  Grid
  GripVertical
  ZoomIn
  ZoomOut
  Hash
  // Work, shops & charts
  ChartBar
  ChartLine
  ChartPie
  Activity
  TrendingUp
  TrendingDown
  Briefcase
  Building
  Book
  BookOpen
  CreditCard
  Wallet
  ShoppingCart
  ShoppingBag
  Gift
  Package
  Truck
  Hammer
  Wrench
  Lightbulb
  Target
  Timer
  Coffee
  Leaf
}

///|
/// Return all registered icon identifiers.
pub fn all_icon_ids() -> Array[IconId] {
  [
    Check,
    X,
    Plus,
    Minus,
    Search,
    Filter,
    Settings,
    Sliders,
    Menu,
    MoreHorizontal,
    MoreVertical,
    Trash,
    Edit,
    Copy,
    Clipboard,
    CheckCheck,
    Save,
    Download,
    Upload,
    Share,
    ExternalLink,
    Refresh,
    RotateCcw,
    RotateCw,
    Undo,
    Redo,
    Lock,
    Unlock,
    Eye,
    EyeOff,
    Bell,
    Bookmark,
    Star,
    Heart,
    Pin,
    Tag,
    Flag,
    Home,
    User,
    Users,
    ArrowUp,
    ArrowDown,
    ArrowLeft,
    ArrowRight,
    ChevronUp,
    ChevronDown,
    ChevronLeft,
    ChevronRight,
    ChevronsUpDown,
    CornerDownLeft,
    File,
    FileText,
    FileCode,
    FilePlus,
    Folder,
    FolderOpen,
    FolderPlus,
    Code,
    Terminal,
    GitBranch,
    GitCommit,
    GitMerge,
    GitPullRequest,
    Bug,
    Cpu,
    Database,
    Layers,
    Layout,
    Sidebar,
    PanelLeft,
    PanelRight,
    PanelBottom,
    Columns,
    Maximize,
    Minimize,
    Command,
    Play,
    Pause,
    StopSquare,
    SkipBack,
    SkipForward,
    Volume2,
    VolumeX,
    Image,
    Video,
    Mic,
    Info,
    AlertCircle,
    AlertTriangle,
    HelpCircle,
    CheckCircle,
    XCircle,
    Loader,
    Sparkles,
    Sun,
    Moon,
    Zap,
    Clock,
    Calendar,
    Palette,
    Pipette,
    Mail,
    Inbox,
    Send,
    Archive,
    Paperclip,
    Link,
    AtSign,
    MessageCircle,
    MessageSquare,
    Phone,
    Globe,
    MapPin,
    Map,
    UserPlus,
    LogIn,
    LogOut,
    ThumbsUp,
    Smile,
    Wifi,
    WifiOff,
    Bluetooth,
    Battery,
    BatteryCharging,
    Power,
    Monitor,
    Laptop,
    Smartphone,
    Keyboard,
    Mouse,
    Printer,
    HardDrive,
    Server,
    Cloud,
    Camera,
    Headphones,
    Music,
    Key,
    Shield,
    Fingerprint,
    Bold,
    Italic,
    Underline,
    Strikethrough,
    Type,
    Heading,
    Quote,
    List,
    ListOrdered,
    ListChecks,
    AlignLeft,
    AlignCenter,
    AlignRight,
    Table,
    Grid,
    GripVertical,
    ZoomIn,
    ZoomOut,
    Hash,
    ChartBar,
    ChartLine,
    ChartPie,
    Activity,
    TrendingUp,
    TrendingDown,
    Briefcase,
    Building,
    Book,
    BookOpen,
    CreditCard,
    Wallet,
    ShoppingCart,
    ShoppingBag,
    Gift,
    Package,
    Truck,
    Hammer,
    Wrench,
    Lightbulb,
    Target,
    Timer,
    Coffee,
    Leaf,
  ]
}

///|
/// Canonical kebab-case Lucide icon name.
pub fn IconId::name(self : IconId) -> String {
  match self {
    Check => "check"
    X => "x"
    Plus => "plus"
    Minus => "minus"
    Search => "search"
    Filter => "filter"
    Settings => "settings"
    Sliders => "sliders"
    Menu => "menu"
    MoreHorizontal => "more-horizontal"
    MoreVertical => "more-vertical"
    Trash => "trash"
    Edit => "edit"
    Copy => "copy"
    Clipboard => "clipboard"
    CheckCheck => "check-check"
    Save => "save"
    Download => "download"
    Upload => "upload"
    Share => "share"
    ExternalLink => "external-link"
    Refresh => "refresh-cw"
    RotateCcw => "rotate-ccw"
    RotateCw => "rotate-cw"
    Undo => "undo"
    Redo => "redo"
    Lock => "lock"
    Unlock => "unlock"
    Eye => "eye"
    EyeOff => "eye-off"
    Bell => "bell"
    Bookmark => "bookmark"
    Star => "star"
    Heart => "heart"
    Pin => "pin"
    Tag => "tag"
    Flag => "flag"
    Home => "home"
    User => "user"
    Users => "users"
    ArrowUp => "arrow-up"
    ArrowDown => "arrow-down"
    ArrowLeft => "arrow-left"
    ArrowRight => "arrow-right"
    ChevronUp => "chevron-up"
    ChevronDown => "chevron-down"
    ChevronLeft => "chevron-left"
    ChevronRight => "chevron-right"
    ChevronsUpDown => "chevrons-up-down"
    CornerDownLeft => "corner-down-left"
    File => "file"
    FileText => "file-text"
    FileCode => "file-code"
    FilePlus => "file-plus"
    Folder => "folder"
    FolderOpen => "folder-open"
    FolderPlus => "folder-plus"
    Code => "code"
    Terminal => "terminal"
    GitBranch => "git-branch"
    GitCommit => "git-commit"
    GitMerge => "git-merge"
    GitPullRequest => "git-pull-request"
    Bug => "bug"
    Cpu => "cpu"
    Database => "database"
    Layers => "layers"
    Layout => "layout-grid"
    Sidebar => "sidebar"
    PanelLeft => "panel-left"
    PanelRight => "panel-right"
    PanelBottom => "panel-bottom"
    Columns => "columns"
    Maximize => "maximize"
    Minimize => "minimize"
    Command => "command"
    Play => "play"
    Pause => "pause"
    StopSquare => "square"
    SkipBack => "skip-back"
    SkipForward => "skip-forward"
    Volume2 => "volume-2"
    VolumeX => "volume-x"
    Image => "image"
    Video => "video"
    Mic => "mic"
    Info => "info"
    AlertCircle => "alert-circle"
    AlertTriangle => "alert-triangle"
    HelpCircle => "help-circle"
    CheckCircle => "check-circle"
    XCircle => "x-circle"
    Loader => "loader"
    Sparkles => "sparkles"
    Sun => "sun"
    Moon => "moon"
    Zap => "zap"
    Clock => "clock"
    Calendar => "calendar"
    Palette => "palette"
    Pipette => "pipette"
    Mail => "mail"
    Inbox => "inbox"
    Send => "send"
    Archive => "archive"
    Paperclip => "paperclip"
    Link => "link"
    AtSign => "at-sign"
    MessageCircle => "message-circle"
    MessageSquare => "message-square"
    Phone => "phone"
    Globe => "globe"
    MapPin => "map-pin"
    Map => "map"
    UserPlus => "user-plus"
    LogIn => "log-in"
    LogOut => "log-out"
    ThumbsUp => "thumbs-up"
    Smile => "smile"
    Wifi => "wifi"
    WifiOff => "wifi-off"
    Bluetooth => "bluetooth"
    Battery => "battery"
    BatteryCharging => "battery-charging"
    Power => "power"
    Monitor => "monitor"
    Laptop => "laptop"
    Smartphone => "smartphone"
    Keyboard => "keyboard"
    Mouse => "mouse"
    Printer => "printer"
    HardDrive => "hard-drive"
    Server => "server"
    Cloud => "cloud"
    Camera => "camera"
    Headphones => "headphones"
    Music => "music"
    Key => "key"
    Shield => "shield"
    Fingerprint => "fingerprint"
    Bold => "bold"
    Italic => "italic"
    Underline => "underline"
    Strikethrough => "strikethrough"
    Type => "type"
    Heading => "heading"
    Quote => "quote"
    List => "list"
    ListOrdered => "list-ordered"
    ListChecks => "list-checks"
    AlignLeft => "align-left"
    AlignCenter => "align-center"
    AlignRight => "align-right"
    Table => "table"
    Grid => "grid-3x3"
    GripVertical => "grip-vertical"
    ZoomIn => "zoom-in"
    ZoomOut => "zoom-out"
    Hash => "hash"
    ChartBar => "chart-column"
    ChartLine => "chart-line"
    ChartPie => "chart-pie"
    Activity => "activity"
    TrendingUp => "trending-up"
    TrendingDown => "trending-down"
    Briefcase => "briefcase"
    Building => "building"
    Book => "book"
    BookOpen => "book-open"
    CreditCard => "credit-card"
    Wallet => "wallet"
    ShoppingCart => "shopping-cart"
    ShoppingBag => "shopping-bag"
    Gift => "gift"
    Package => "package"
    Truck => "truck"
    Hammer => "hammer"
    Wrench => "wrench"
    Lightbulb => "lightbulb"
    Target => "target"
    Timer => "timer"
    Coffee => "coffee"
    Leaf => "leaf"
  }
}

///|
/// The `IconId` of a name: the one from `IconId::name`, or the one Lucide
/// uses today where that differs (`pencil` for `edit`).
pub fn IconId::from_name(name : String) -> IconId? {
  match name {
    "sliders-horizontal" => return Some(Sliders)
    "ellipsis" => return Some(MoreHorizontal)
    "ellipsis-vertical" => return Some(MoreVertical)
    "trash-2" => return Some(Trash)
    "pencil" => return Some(Edit)
    "undo-2" => return Some(Undo)
    "redo-2" => return Some(Redo)
    "circle-check" => return Some(CheckCircle)
    "fingerprint-pattern" => return Some(Fingerprint)
    _ => ()
  }
  for id in all_icon_ids() {
    if id.name() == name {
      return Some(id)
    }
  }
  None
}

///|
/// Optional Apple SF Symbols equivalent name for native macOS/iOS rendering.
pub fn IconId::sf_symbol(self : IconId) -> String? {
  match self {
    Check => Some("checkmark")
    X => Some("xmark")
    Plus => Some("plus")
    Minus => Some("minus")
    Search => Some("magnifyingglass")
    Filter => Some("line.3.horizontal.decrease.circle")
    Settings => Some("gearshape")
    Sliders => Some("slider.horizontal.3")
    Menu => Some("line.3.horizontal")
    MoreHorizontal => Some("ellipsis")
    MoreVertical => Some("ellipsis")
    Trash => Some("trash")
    Edit => Some("pencil")
    Copy => Some("doc.on.doc")
    Clipboard => Some("clipboard")
    CheckCheck => Some("checkmark.circle")
    Save => Some("square.and.arrow.down")
    Download => Some("arrow.down.circle")
    Upload => Some("arrow.up.circle")
    Share => Some("square.and.arrow.up")
    ExternalLink => Some("arrow.up.right.square")
    Refresh => Some("arrow.clockwise")
    RotateCcw => Some("arrow.counterclockwise")
    RotateCw => Some("arrow.clockwise")
    Undo => Some("arrow.uturn.backward")
    Redo => Some("arrow.uturn.forward")
    Lock => Some("lock")
    Unlock => Some("lock.open")
    Eye => Some("eye")
    EyeOff => Some("eye.slash")
    Bell => Some("bell")
    Bookmark => Some("bookmark")
    Star => Some("star")
    Heart => Some("heart")
    Pin => Some("pin")
    Tag => Some("tag")
    Flag => Some("flag")
    Home => Some("house")
    User => Some("person")
    Users => Some("person.2")
    ArrowUp => Some("arrow.up")
    ArrowDown => Some("arrow.down")
    ArrowLeft => Some("arrow.left")
    ArrowRight => Some("arrow.right")
    ChevronUp => Some("chevron.up")
    ChevronDown => Some("chevron.down")
    ChevronLeft => Some("chevron.left")
    ChevronRight => Some("chevron.right")
    ChevronsUpDown => Some("chevron.up.chevron.down")
    CornerDownLeft => Some("return")
    File => Some("doc")
    FileText => Some("doc.text")
    FileCode => Some("doc.text.magnifyingglass")
    FilePlus => Some("doc.badge.plus")
    Folder => Some("folder")
    FolderOpen => Some("folder")
    FolderPlus => Some("folder.badge.plus")
    Code => Some("chevron.left.forwardslash.chevron.right")
    Terminal => Some("terminal")
    GitBranch => Some("arrow.triangle.branch")
    GitCommit => Some("circle.circle")
    GitMerge => Some("arrow.triangle.merge")
    GitPullRequest => Some("arrow.triangle.pull")
    Bug => Some("ladybug")
    Cpu => Some("cpu")
    Database => Some("cylinder.split.1x2")
    Layers => Some("square.3.layers.3d")
    Layout => Some("square.grid.2x2")
    Sidebar => Some("sidebar.left")
    PanelLeft => Some("sidebar.left")
    PanelRight => Some("sidebar.right")
    PanelBottom => Some("rectangle.bottomthird.inset.filled")
    Columns => Some("rectangle.split.2x1")
    Maximize => Some("arrow.up.left.and.arrow.down.right")
    Minimize => Some("arrow.down.right.and.arrow.up.left")
    Command => Some("command")
    Play => Some("play.fill")
    Pause => Some("pause.fill")
    StopSquare => Some("stop.fill")
    SkipBack => Some("backward.end.fill")
    SkipForward => Some("forward.end.fill")
    Volume2 => Some("speaker.wave.2")
    VolumeX => Some("speaker.slash")
    Image => Some("photo")
    Video => Some("video")
    Mic => Some("mic")
    Info => Some("info.circle")
    AlertCircle => Some("exclamationmark.circle")
    AlertTriangle => Some("exclamationmark.triangle")
    HelpCircle => Some("questionmark.circle")
    CheckCircle => Some("checkmark.circle")
    XCircle => Some("xmark.circle")
    Loader => Some("arrow.2.circlepath")
    Sparkles => Some("sparkles")
    Sun => Some("sun.max")
    Moon => Some("moon")
    Zap => Some("bolt")
    Clock => Some("clock")
    Calendar => Some("calendar")
    Palette => Some("paintpalette")
    Pipette => Some("eyedropper")
    Mail => Some("envelope")
    Inbox => Some("tray")
    Send => Some("paperplane")
    Archive => Some("archivebox")
    Paperclip => Some("paperclip")
    Link => Some("link")
    AtSign => Some("at")
    MessageCircle => Some("message")
    MessageSquare => Some("bubble.left")
    Phone => Some("phone")
    Globe => Some("globe")
    MapPin => Some("mappin.and.ellipse")
    Map => Some("map")
    UserPlus => Some("person.badge.plus")
    LogIn => Some("arrow.right.to.line")
    LogOut => Some("rectangle.portrait.and.arrow.right")
    ThumbsUp => Some("hand.thumbsup")
    Smile => Some("face.smiling")
    Wifi => Some("wifi")
    WifiOff => Some("wifi.slash")
    Bluetooth => Some("dot.radiowaves.left.and.right")
    Battery => Some("battery.0")
    BatteryCharging => Some("battery.100.bolt")
    Power => Some("power")
    Monitor => Some("display")
    Laptop => Some("laptopcomputer")
    Smartphone => Some("iphone")
    Keyboard => Some("keyboard")
    Mouse => Some("computermouse")
    Printer => Some("printer")
    HardDrive => Some("internaldrive")
    Server => Some("server.rack")
    Cloud => Some("cloud")
    Camera => Some("camera")
    Headphones => Some("headphones")
    Music => Some("music.note")
    Key => Some("key")
    Shield => Some("shield")
    Fingerprint => Some("touchid")
    Bold => Some("bold")
    Italic => Some("italic")
    Underline => Some("underline")
    Strikethrough => Some("strikethrough")
    Type => Some("textformat")
    Heading => Some("textformat.size")
    Quote => Some("text.quote")
    List => Some("list.bullet")
    ListOrdered => Some("list.number")
    ListChecks => Some("checklist")
    AlignLeft => Some("text.alignleft")
    AlignCenter => Some("text.aligncenter")
    AlignRight => Some("text.alignright")
    Table => Some("tablecells")
    Grid => Some("square.grid.3x3")
    GripVertical => Some("line.3.horizontal")
    ZoomIn => Some("plus.magnifyingglass")
    ZoomOut => Some("minus.magnifyingglass")
    Hash => Some("number")
    ChartBar => Some("chart.bar")
    ChartLine => Some("chart.xyaxis.line")
    ChartPie => Some("chart.pie")
    Activity => Some("waveform.path.ecg")
    TrendingUp => Some("chart.line.uptrend.xyaxis")
    TrendingDown => Some("chart.line.downtrend.xyaxis")
    Briefcase => Some("briefcase")
    Building => Some("building.2")
    Book => Some("book.closed")
    BookOpen => Some("book")
    CreditCard => Some("creditcard")
    Wallet => Some("wallet.pass")
    ShoppingCart => Some("cart")
    ShoppingBag => Some("bag")
    Gift => Some("gift")
    Package => Some("shippingbox")
    Truck => Some("box.truck")
    Hammer => Some("hammer")
    Wrench => Some("wrench")
    Lightbulb => Some("lightbulb")
    Target => Some("target")
    Timer => Some("timer")
    Coffee => Some("cup.and.saucer")
    Leaf => Some("leaf")
  }
}
