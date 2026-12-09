import "./recipes-boot.ts";
import { installGeneratedRecipePacks } from "./generated/recipe-packs.ts";

// Codegen skins (default / new-york / cartoon). Core only hosts the registry API.
installGeneratedRecipePacks();

export { Avatar, type AvatarProps, type AvatarSize, type AvatarTone } from "./avatar.tsx";
export {
  applyDesignSystem,
  DesignSystemProvider,
  registerDesignSystem,
  useDesignSystem,
  type DesignSystemProviderProps,
  type DesignSystemSpecInput,
} from "./design-system.ts";
export { Badge, type BadgeProps, type BadgeVariant } from "./badge.tsx";
export { Button, type ButtonProps, type ButtonSize, type ButtonVariant } from "./button.tsx";
export { Composer, type ComposerProps } from "./composer.tsx";
export { Field, type FieldProps } from "./field.tsx";
export { Kbd, type KbdProps } from "./kbd.tsx";
export { Label, type LabelProps, type LabelSize, type LabelTone } from "./label.tsx";
export {
  Markdown,
  markdownPartClass,
  type MarkdownProps,
  type MarkdownTone,
  parseStreamingMarkdown,
  repairStreaming,
  splitCompletedBlocks,
  blockSignature,
} from "./markdown.tsx";
export {
  parseInline,
  parseMarkdown,
  type Block,
  type Span,
  type SpanStyle,
} from "./markdown-parse.ts";
export type { StreamBlock, StreamingSplit } from "./markdown-streaming.ts";
export { Menu, type MenuItem, type MenuProps } from "./menu.tsx";
export { ContextMenu, type ContextMenuProps } from "./context-menu.tsx";
export { Separator as MenuSeparator } from "./separator.tsx";
export { Popover, type OverlayAlign, type OverlayPlacement, type PopoverProps } from "./popover.tsx";
export { HoverCard, type HoverCardProps } from "./hover-card.tsx";
export { Sheet, type SheetProps, type SheetSide } from "./sheet.tsx";
export {
  Tooltip,
  TOOLTIP_DELAY_MS,
  TOOLTIP_WARM_MS,
  markTooltipWarm,
  resetTooltipWarm,
  tooltipDelaySeconds,
  tooltipWarmUntil,
  type TooltipProps,
} from "./tooltip.tsx";
export { Select, type SelectOption, type SelectProps } from "./select.tsx";
export {
  Combobox,
  COMBOBOX_LIST_HEIGHT,
  COMBOBOX_ROW_HEIGHT,
  COMBOBOX_VIRTUALIZE_AFTER,
  type ComboboxOption,
  type ComboboxProps,
} from "./combobox.tsx";
export {
  Toast,
  ToastRegion,
  toastSafeEdges,
  type ToastItem,
  type ToastPlacement,
  type ToastProps,
  type ToastRegionProps,
} from "./toast.tsx";
export {
  createToastStore,
  useToastStore,
  type ToastPushInput,
  type ToastStore,
  type ToastStoreOptions,
} from "./toast-store.ts";
export {
  canCommitOnEnter,
  firstEnabledIndex,
  rankOptions,
  stepEnabledIndex,
  type KitOption,
} from "./option-model.ts";
export { Message, type MessageProps, type MessageRole } from "./message.tsx";
export {
  enrichMessageList,
  messageEnterStaggerById,
  defaultDayKey,
  type EnrichMessageListOptions,
  type MessageAttachment,
  type MessageGroupPos,
  type MessageLinkPreview,
  type MessageListItem,
  type MessageListPreset,
  type MessageListRow,
  type MessageReaction,
} from "./message-list-model.ts";
export { MessageList, type MessageListHandle, type MessageListProps } from "./message-list.tsx";
export {
  MessageItem,
  MessagePartsBody,
  type MessageItemCtx,
  type MessageItemProps,
  type MessageItemSlots,
} from "./message-item.tsx";
export {
  canPresentContextMenu,
  defaultMessageLongPress,
  mergeMessageGestures,
  resolveMessageGestures,
  type MessageGesturePoint,
  type MessageGestureTarget,
  type MessageGestures,
  type ResolvedMessageGestures,
} from "./message-gestures.ts";
export {
  DEFAULT_COT_GROUP_BY,
  effectiveParts,
  groupAdjacentParts,
  groupPartByType,
  primaryTextFromParts,
  type MessageDataPart,
  type MessageFilePart,
  type MessageImagePart,
  type MessagePart,
  type MessagePartStatus,
  type MessagePartsSource,
  type MessageReasoningPart,
  type MessageTextPart,
  type MessageToolCallPart,
  type PartTreeNode,
} from "./message-parts.ts";
export {
  DEFAULT_BUBBLE_MAX_CAP,
  DEFAULT_BUBBLE_MAX_FRACTION,
  DEFAULT_BUBBLE_MAX_MIN,
  DEFAULT_BUBBLE_MAX_W,
  bubbleColumnLayout,
  type MessageBubbleMaxW,
} from "./message-width.ts";
export {
  DefaultMessageActionBar,
  MessageAttachments,
  MessageFilePartView,
  MessageImagePartView,
  MessageLinkPreviewCard,
  MessageReactions,
  MessageReplyQuote,
  MessageTags,
} from "./message-chrome.tsx";
export {
  MESSAGE_SLOT_MONO,
  MESSAGE_SLOT_SM,
  graphemeGreedyBreaks,
  graphemeSegmenterAvailable,
  messageEstimateTextHeight,
  messageLineCount,
  messageWrapLines,
} from "./message-measure.ts";
export {
  MessageUrlImage,
  resolveMessageImageSrc,
  type MessageImageSrc,
  type MessageUrlImageProps,
} from "./message-image.tsx";
export { MessageEnter, type MessageEnterProps } from "./message-enter.tsx";
// MessageScrollFeel* / createMessageItemScrollFeel — internal. Row motion is
export {
  retainMessageWindow,
  prependMessages,
  appendMessages,
  indexOfMessageId,
  openTailWindow,
  slidingWindowSize,
  windowAtLiveEnd,
  windowHasOlder,
  windowHasNewer,
  expandWindowOlder,
  expandWindowNewer,
  syncWindowToSource,
  openWindowAtIndex,
  sliceSlidingWindow,
  rowOffsetAfterPrepend,
  type MessageWindow,
  type MessageWindowOpts,
  type SlidingMessageWindow,
} from "./message-window.ts";
export {
  MESSAGE_ROW_PAD_OPEN,
  MESSAGE_ROW_PAD_TIGHT,
  MESSAGE_DAY_PAD_Y,
  MESSAGE_BUBBLE_PAD_Y,
  MESSAGE_LINE_PX,
  MESSAGE_HEADER_H,
  messageRowPad,
  messageInterItemGap,
  type MessageRowPad,
} from "./message-spacing.ts";
export {
  MessagePartInProgress,
  MessageTextPartView,
  MessageReasoningPartView,
  MessageToolCallPartView,
  MessageDataPartView,
  MessageBranchPickerLite,
  type MessageTextPartViewProps,
  type MessageReasoningPartViewProps,
  type MessageToolCallPartViewProps,
  type MessageDataPartViewProps,
  type MessageBranchPickerLiteProps,
} from "./message-ai-parts.tsx";
export {
  MessageDaySeparator,
  MessageTimeInsert,
  defaultDayFormat,
  defaultInlineTimeFormat,
  wantsDaySeparators,
  type MessageTimeStrategy,
  type MessageTimeWhere,
} from "./message-time.tsx";
export { Separator, type SeparatorOrientation, type SeparatorProps } from "./separator.tsx";
export { Skeleton, type SkeletonKind, type SkeletonProps } from "./skeleton.tsx";
export { Switch, type SwitchProps } from "./switch.tsx";
export { Slider, type SliderProps } from "./slider.tsx";
export { Accordion, type AccordionItem, type AccordionProps } from "./accordion.tsx";
export { Breadcrumb, type BreadcrumbItem, type BreadcrumbProps } from "./breadcrumb.tsx";
export { Callout, type CalloutProps, type CalloutTone } from "./callout.tsx";
export {
  Card,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardRoot,
  CardTitle,
  type CardProps,
} from "./card.tsx";
export { Checkbox, type CheckboxProps } from "./checkbox.tsx";
export { Chip, type ChipProps } from "./chip.tsx";
export { CopyButton, type CopyButtonProps } from "./copy-button.tsx";
export {
  IconButton,
  type IconButtonProps,
  type IconButtonSize,
  type IconButtonVariant,
} from "./icon-button.tsx";
export {
  Pagination,
  paginationTokens,
  type PaginationProps,
  type PaginationToken,
} from "./pagination.tsx";
export { Progress, progressFraction, type ProgressProps } from "./progress.tsx";
export { RadioGroup, type RadioGroupProps, type RadioOption } from "./radio.tsx";
export { Spinner, type SpinnerProps, type SpinnerSize } from "./spinner.tsx";
export { Stepper, stepperNext, type StepperProps } from "./stepper.tsx";
export { ToggleGroup, type ToggleGroupProps, type ToggleItem } from "./toggle-group.tsx";
export {
  CodeInput,
  codeInputLines,
  CODE_INPUT_INSET,
  CODE_INPUT_LINE,
  type CodeInputKey,
  type CodeInputProps,
} from "./code-input.tsx";
export { Tabs, type TabItem, type TabsProps } from "./tabs.tsx";
export {
  Thread,
  threadMessageToListItem,
  type ThreadMessage,
  type ThreadProps,
} from "./thread.tsx";
export {
  ThreadList,
  type ThreadListItem,
  type ThreadListProps,
  type ThreadListReorder,
} from "./thread-list.tsx";
// Tool kit: dense panes for inspectors and DevTools (architecture/devtools.md).
export {
  EmptyState,
  Rule,
  SearchField,
  SegmentedControl,
  StatusDot,
  ToolButton,
  Toolbar,
  ToolbarDivider,
  ToolbarSpacer,
  type EmptyStateProps,
  type SearchFieldProps,
  type SegmentItem,
  type SegmentedControlProps,
  type ToolButtonProps,
  type ToolbarProps,
} from "./tool.tsx";
export { SplitView, type SplitViewProps, type SplitSize } from "./split-view.tsx";
export {
  SPLIT_DIVIDER_PX,
  clampSplitPx,
  collapseThresholdPx,
  formatPercentSize,
  isPercentSize,
  parsePercentRatio,
  pxToSplitSize,
  shouldSnapCollapse,
  splitSizeToPx,
} from "./split-model.ts";
export {
  DataTable,
  type DataTableHandle,
  type DataTableProps,
  type MenuEntry,
  type TableColumn,
} from "./data-table.ts";
export { TreeView, type TreeViewHandle, type TreeViewProps } from "./tree-view.ts";
export { ObjectInspector, type ObjectInspectorProps } from "./object-inspector.ts";
export {
  PropertyList,
  Section,
  type PropertyItem,
  type PropertyListProps,
  type SectionProps,
} from "./property-list.tsx";
export { createDoublePress, useListKeys, type ListKey } from "./list-keys.ts";
export {
  BarChart,
  Meter,
  MetricCard,
  TimelineBar,
  barHeights,
  type BarChartProps,
  type MeterProps,
  type MetricCardProps,
  type TimelineBarProps,
} from "./charts.ts";
export { CodeView, type CodeViewHandle, type CodeViewProps } from "./code-view.ts";
export { gutterDigits, splitLines, tokenizeLine, type CodeToken } from "./code-model.ts";
export {
  HIGHLIGHT_BUDGET_MS,
  codeBlockTokens,
  highlightCode,
  highlightComplete,
  setHighlightProvider,
  getHighlightProvider,
  hostHighlightProvider,
  installHostHighlightProvider,
  toneFromClass,
  type HighlightProvider,
  type HighlightResult,
  type HighlightSpan,
  type HighlightTokenClass,
} from "./code-highlight.ts";
export {
  normalizeLatexDelimiters,
  setMathRenderer,
  getMathRenderer,
  shapedMathText,
  renderMath,
  splitMathSegments,
  type MathDisplay,
  type MathRenderRequest,
  type MathRenderer,
} from "./markdown-math.ts";
export { CODE_PAD, columnFloor, type CalloutKind, type TableCell } from "./markdown-parse.ts";
export * from "./format.ts";
export { vizClassLiterals, type SeriesTone } from "./viz-classes.ts";
export * from "./table-model.ts";
export * from "./bounded.ts";
export * from "./tree-model.ts";
export * from "./object-model.ts";
export {
  codeTextClass,
  codeCellClass,
  toneTextClass,
  toneCellClass,
  rowClass,
  statusDotClass,
  toolColumnClass,
  toolFillClass,
  toolRowClass,
  toolStripClass,
  toolClassLiterals,
  type CodeTone,
  type RowFace,
  type StatusTone,
  type ToolTone,
} from "./tool-classes.ts";
export {
  createPersisted,
  decodePersisted,
  memoryPersistBackend,
  setPersistBackend,
  type PersistBackend,
  type PersistedOptions,
} from "./persisted.ts";
export {
  fuzzyMatch,
  formatKeys,
  rankCommands,
  stepIndex,
  type Command,
  type FuzzyMatch,
  type RankedCommand,
} from "./command-model.ts";
export {
  CommandPalette,
  ShortcutSheet,
  type CommandPaletteProps,
  type ShortcutSheetProps,
} from "./command-palette.tsx";
export {
  contentSize,
  formatEdge,
  spacingFromClasses,
  type BoxSpacing,
  type EdgeValue,
  type Edges,
} from "./box-model.ts";
export {
  BoxModel,
  BoxModelView,
  type BoxModelProps,
  type BoxModelViewProps,
} from "./box-model-view.tsx";
export {
  StackedBar,
  segmentWeights,
  stackedBarClassLiterals,
  type StackedBarProps,
  type StackedSegment,
} from "./stacked-bar.ts";
export {
  FrameTimeline,
  MAX_FRAME_WINDOW,
  clampWindow,
  frameScale,
  frameTimelineClassLiterals,
  panWindow,
  tailWindow,
  zoomWindow,
  type FrameBar,
  type FrameTimelineProps,
  type FrameWindow,
} from "./frame-timeline.ts";

export {
  PAD,
  GAP,
  HIT,
  HEADER,
  EASE,
  uid,
  makePane,
  makeTab,
  clamp,
  lerp,
  shrink,
  sameRect,
  panesOf,
  splitsOf,
  findPane,
  findSplit,
  replaceNode,
  place,
  layoutBox,
  gridFor,
  tileClass,
  splitFocused,
  closeFocused,
  SplitSurface,
  type Rect,
  type Pane,
  type Split,
  type Node,
  type Tab,
  type Gap,
  type Ghost,
  type SplitMotion,
  type OpenMotion,
  type StageDrag,
  type Viewport,
  type SplitSurfaceProps,
} from "./split/index.ts";

export { Menubar, type MenubarItem, type MenubarMenu, type MenubarProps } from "./menubar.ts";
export {
  AspectRatio,
  parseAspectRatio,
  type AspectRatioPreset,
  type AspectRatioProps,
} from "./aspect-ratio.ts";
export {
  AreaChart,
  BandBarChart,
  LineChart,
  PieChart,
  buildAreaChartSvg,
  buildBandBarChartSvg,
  buildLineChartSvg,
  buildPieChartSvg,
  type AreaChartProps,
  type BandBarChartProps,
  type BandBarDatum,
  type ChartCurve,
  type LineChartProps,
  type PieChartProps,
  type PieSlice,
} from "./charts-pro.ts";
export {
  DiffView,
  computeLineDiff,
  pairSplitRows,
  type DiffLine,
  type DiffLineKind,
  type DiffMode,
  type DiffSplitRow,
  type DiffViewProps,
} from "./diff-view.ts";
export {
  MathFormula,
  formatMathFormula,
  parseSimpleFraction,
  type MathFormulaProps,
  type MathFractionParts,
} from "./math-formula.ts";
export {
  DrawingCanvas,
  buildDrawingCanvasSvg,
  type DrawingCanvasProps,
  type DrawingPoint,
  type DrawingStroke,
} from "./drawing-canvas.ts";
export {
  EmojiPicker,
  DEFAULT_EMOJI_CATALOG,
  filterEmojis,
  pushRecentEmoji,
  type EmojiCategory,
  type EmojiItem,
  type EmojiPickerProps,
} from "./emoji-picker.ts";
export {
  TerminalView,
  parseAnsiSpans,
  type TerminalLine,
  type TerminalSpan,
  type TerminalTone,
  type TerminalViewProps,
} from "./terminal-view.ts";
export {
  NumberRoller,
  formatNumberRollerValue,
  numberRollerSlots,
  type NumberRollerProps,
} from "./number-roller.tsx";
