import 'dart:math' as math;

import 'package:dnd/theme/dnd_motion.dart';
import 'package:material_ui/material_ui.dart';

const double _kMenuItemHeight = kMinInteractiveDimension;
const double _kDenseButtonHeight = 24.0;
const EdgeInsets _kUnalignedButtonPadding = EdgeInsets.zero;
const EdgeInsetsGeometry _kUnalignedMenuMargin = EdgeInsetsDirectional.only(
  start: 16.0,
  end: 24.0,
);

/// Material dropdown trigger with an anchored scale+fade menu panel.
///
/// Mirrors the `DropdownButton` API and visuals while applying the app's
/// Material 3 anchored menu motion and reduced-motion behavior.
class DndDropdownButton<T> extends StatefulWidget {
  final List<DropdownMenuItem<T>>? items;
  final T? value;
  final Widget? hint;
  final Widget? disabledHint;
  final ValueChanged<T?>? onChanged;
  final VoidCallback? onTap;
  final int elevation;
  final TextStyle? style;
  final Widget? underline;
  final Widget? icon;
  final Color? iconDisabledColor;
  final Color? iconEnabledColor;
  final double iconSize;
  final bool isDense;
  final bool isExpanded;
  final double? itemHeight;
  final double? menuWidth;
  final Color? focusColor;
  final FocusNode? focusNode;
  final bool autofocus;
  final Color? dropdownColor;
  final double? menuMaxHeight;
  final bool? enableFeedback;
  final AlignmentGeometry alignment;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool barrierDismissible;
  final MouseCursor? mouseCursor;
  final MouseCursor? dropdownMenuItemMouseCursor;
  final InputDecoration? _inputDecoration;
  final bool _isEmpty;

  DndDropdownButton({
    super.key,
    required this.items,
    this.selectedItemBuilder,
    this.value,
    this.hint,
    this.disabledHint,
    required this.onChanged,
    this.onTap,
    this.elevation = 8,
    this.style,
    this.underline,
    this.icon,
    this.iconDisabledColor,
    this.iconEnabledColor,
    this.iconSize = 24.0,
    this.isDense = false,
    this.isExpanded = false,
    this.itemHeight,
    this.menuWidth,
    this.focusColor,
    this.focusNode,
    this.autofocus = false,
    this.dropdownColor,
    this.menuMaxHeight,
    this.enableFeedback,
    this.alignment = AlignmentDirectional.centerStart,
    this.borderRadius,
    this.padding,
    this.barrierDismissible = true,
    this.mouseCursor,
    this.dropdownMenuItemMouseCursor,
  }) : assert(
         items == null ||
             items.isEmpty ||
             value == null ||
             items.where((item) => item.value == value).length == 1,
         "There should be exactly one item with [DndDropdownButton]'s value: "
         '$value.',
       ),
       assert(itemHeight == null || itemHeight >= kMinInteractiveDimension),
       _inputDecoration = null,
       _isEmpty = false;

  DndDropdownButton._formField({
    super.key,
    required this.items,
    this.selectedItemBuilder,
    this.value,
    this.hint,
    this.disabledHint,
    required this.onChanged,
    this.onTap,
    this.elevation = 8,
    this.style,
    this.icon,
    this.iconDisabledColor,
    this.iconEnabledColor,
    this.iconSize = 24.0,
    this.isDense = false,
    this.isExpanded = false,
    this.itemHeight,
    this.focusColor,
    this.focusNode,
    this.autofocus = false,
    this.dropdownColor,
    this.menuMaxHeight,
    this.enableFeedback,
    this.alignment = AlignmentDirectional.centerStart,
    this.borderRadius,
    this.padding,
    this.barrierDismissible = true,
    this.mouseCursor,
    this.dropdownMenuItemMouseCursor,
    required this._inputDecoration,
    required this._isEmpty,
  }) : assert(
         items == null ||
             items.isEmpty ||
             value == null ||
             items.where((item) => item.value == value).length == 1,
         "There should be exactly one item with [DndDropdownButton]'s value: "
         '$value.',
       ),
       assert(itemHeight == null || itemHeight >= kMinInteractiveDimension),
       underline = null,
       menuWidth = null;

  final DropdownButtonBuilder? selectedItemBuilder;

  @override
  State<DndDropdownButton<T>> createState() => _DndDropdownButtonState<T>();
}

class _DndDropdownButtonState<T> extends State<DndDropdownButton<T>> {
  int? _selectedIndex;
  _DndDropdownRoute<T>? _dropdownRoute;
  Orientation? _lastOrientation;
  FocusNode? _internalNode;
  bool _isHovering = false;
  bool _hasPrimaryFocus = false;
  bool _isMenuExpanded = false;

  FocusNode get focusNode => widget.focusNode ?? _internalNode!;

  @override
  void initState() {
    super.initState();
    _updateSelectedIndex();
    if (widget.focusNode == null) {
      _internalNode = FocusNode(debugLabel: '${widget.runtimeType}');
    }
    focusNode.addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    _removeDropdownRoute();
    focusNode.removeListener(_handleFocusChanged);
    _internalNode?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DndDropdownButton<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChanged);
      if (_internalNode != null && widget.focusNode != null) {
        _internalNode!.dispose();
        _internalNode = null;
      }
      if (widget.focusNode == null) {
        _internalNode = FocusNode(debugLabel: '${widget.runtimeType}');
      }
      _hasPrimaryFocus = focusNode.hasPrimaryFocus;
      focusNode.addListener(_handleFocusChanged);
    }
    _updateSelectedIndex();
  }

  void _handleFocusChanged() {
    if (_hasPrimaryFocus != focusNode.hasPrimaryFocus) {
      setState(() => _hasPrimaryFocus = focusNode.hasPrimaryFocus);
    }
  }

  void _updateSelectedIndex() {
    final items = widget.items;
    if (items == null ||
        items.isEmpty ||
        (widget.value == null &&
            items
                .where((item) => item.enabled && item.value == widget.value)
                .isEmpty)) {
      _selectedIndex = null;
      return;
    }
    for (var index = 0; index < items.length; index++) {
      if (items[index].value == widget.value) {
        _selectedIndex = index;
        return;
      }
    }
    _selectedIndex = null;
  }

  bool get _enabled =>
      widget.items != null &&
      widget.items!.isNotEmpty &&
      widget.onChanged != null;

  TextStyle? get _textStyle =>
      widget.style ?? Theme.of(context).textTheme.titleMedium;

  void _removeDropdownRoute() {
    _dropdownRoute?._dismiss();
    _dropdownRoute = null;
    _lastOrientation = null;
  }

  Orientation _orientation(BuildContext context) {
    final result = MediaQuery.maybeOrientationOf(context);
    if (result != null) return result;
    final size = View.of(context).physicalSize;
    return size.width > size.height
        ? Orientation.landscape
        : Orientation.portrait;
  }

  void _handleTap() {
    if (!_enabled) return;
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay;
    final overlayBox =
        (overlay?.context.findRenderObject() ??
                navigator.context.findRenderObject())
            as RenderBox?;
    final buttonBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null || buttonBox == null) return;
    final buttonRect =
        buttonBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
        buttonBox.size;
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final margin = ButtonTheme.of(context).alignedDropdown
        ? EdgeInsets.zero
        : _kUnalignedMenuMargin.resolve(textDirection);
    final items = widget.items!;
    final reduceMotion = DndMotion.reduceMotion(context);
    final route = _DndDropdownRoute<T>(
      items: items,
      buttonRect: margin.inflateRect(buttonRect),
      selectedIndex: _selectedIndex,
      itemHeight: widget.itemHeight,
      menuMaxHeight: widget.menuMaxHeight,
      menuWidth: widget.menuWidth,
      dropdownColor: widget.dropdownColor,
      elevation: widget.elevation,
      borderRadius: widget.borderRadius,
      barrierDismissible: widget.barrierDismissible,
      textStyle: _textStyle ?? const TextStyle(),
      enableFeedback: widget.enableFeedback ?? true,
      mouseCursor: widget.mouseCursor,
      dropdownMenuItemMouseCursor: widget.dropdownMenuItemMouseCursor,
      alignment: widget.alignment,
      padding: widget.padding,
      reduceMotion: reduceMotion,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    );
    _dropdownRoute = route;
    focusNode.requestFocus();
    setState(() => _isMenuExpanded = true);
    widget.onTap?.call();
    navigator.push<_DndDropdownResult<T>>(route).then((result) {
      _removeDropdownRoute();
      if (!mounted) return;
      setState(() => _isMenuExpanded = false);
      if (result != null) {
        widget.onChanged?.call(result.result);
      }
    });
  }

  double _denseButtonHeight(BuildContext context) {
    final style = _textStyle ?? const TextStyle();
    final fontSize = style.fontSize ?? 14.0;
    final lineHeight = style.height ?? 1.2;
    final scaled = MediaQuery.textScalerOf(context)
        .scale(fontSize * lineHeight);
    return math.max(scaled, math.max(widget.iconSize, _kDenseButtonHeight));
  }

  Color _iconColor(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    if (_enabled) {
      return widget.iconEnabledColor ??
          (brightness == Brightness.light
              ? Colors.grey.shade700
              : Colors.white70);
    }
    return widget.iconDisabledColor ??
        (brightness == Brightness.light
            ? Colors.grey.shade400
            : Colors.white10);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final newOrientation = _orientation(context);
    _lastOrientation ??= newOrientation;
    if (_lastOrientation != newOrientation) {
      _removeDropdownRoute();
      _lastOrientation = newOrientation;
    }

    final List<Widget> items;
    if (widget.selectedItemBuilder != null) {
      items = List<Widget>.of(widget.selectedItemBuilder!(context));
    } else {
      items = widget.items != null ? List<Widget>.of(widget.items!) : [];
    }

    int? hintIndex;
    if (widget.hint != null || (!_enabled && widget.disabledHint != null)) {
      final displayedHint = _enabled
          ? widget.hint!
          : widget.disabledHint ?? widget.hint!;
      hintIndex = items.length;
      items.add(
        DefaultTextStyle(
          style: (_textStyle ?? const TextStyle()).copyWith(
            color: theme.hintColor,
          ),
          child: IgnorePointer(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _kMenuItemHeight),
              child: Align(alignment: widget.alignment, child: displayedHint),
            ),
          ),
        ),
      );
    }

    final EdgeInsetsGeometry effectivePadding = widget._inputDecoration == null
        ? (widget.padding ?? _kUnalignedButtonPadding)
        : (widget.padding ?? EdgeInsets.zero);

    final Widget innerItemsWidget;
    if (items.isEmpty) {
      innerItemsWidget = const SizedBox.shrink();
    } else {
      innerItemsWidget = IndexedStack(
        index: _selectedIndex ?? hintIndex,
        alignment: widget.alignment,
        children: widget.isDense
            ? items
            : items
                  .map(
                    (item) => widget.itemHeight != null
                        ? SizedBox(height: widget.itemHeight, child: item)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [item],
                          ),
                  )
                  .toList(),
      );
    }

    final effectiveIcon = IconTheme(
      data: IconThemeData(color: _iconColor(context), size: widget.iconSize),
      child: widget.icon ?? const Icon(Icons.arrow_drop_down),
    );

    Widget result = DefaultTextStyle(
      style: _enabled
          ? (_textStyle ?? const TextStyle())
          : (_textStyle ?? const TextStyle()).copyWith(
              color: theme.disabledColor,
            ),
      child: SizedBox(
        height: widget.isDense ? _denseButtonHeight(context) : null,
        child: Padding(
          padding: effectivePadding.resolve(Directionality.of(context)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isExpanded)
                Expanded(child: innerItemsWidget)
              else
                innerItemsWidget,
              if (widget._inputDecoration == null) effectiveIcon,
            ],
          ),
        ),
      ),
    );

    if (!DropdownButtonHideUnderline.at(context) && widget.underline != null) {
      result = Stack(
        children: [
          result,
          Positioned(
            left: 0,
            right: 0,
            bottom: (widget.isDense || widget.itemHeight == null) ? 0.0 : 8.0,
            child: widget.underline!,
          ),
        ],
      );
    } else if (!DropdownButtonHideUnderline.at(context) &&
        widget._inputDecoration == null) {
      result = Stack(
        children: [
          result,
          Positioned(
            left: 0,
            right: 0,
            bottom: (widget.isDense || widget.itemHeight == null) ? 0.0 : 8.0,
            child: Container(
              height: 1.0,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFFBDBDBD), width: 0.0),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final effectiveMouseCursor = WidgetStateProperty.resolveAs<MouseCursor>(
      widget.mouseCursor ?? WidgetStateMouseCursor.adaptiveClickable,
      <WidgetState>{if (!_enabled) WidgetState.disabled},
    );

    if (widget._inputDecoration != null) {
      final bool filled =
          widget._inputDecoration!.filled ?? theme.inputDecorationTheme.filled;
      final bool outlined =
          widget._inputDecoration!.border?.isOutline ??
          theme.inputDecorationTheme.border?.isOutline ??
          false;
      final suffixIconEndMargin = (filled || outlined) ? 12.0 : 0.0;
      var effectiveDecoration = widget._inputDecoration!.copyWith(
        suffixIconConstraints: BoxConstraints(
          minWidth: widget.iconSize + suffixIconEndMargin,
          minHeight: widget.iconSize,
        ),
        suffixIcon: Padding(
          padding: EdgeInsetsDirectional.only(end: suffixIconEndMargin),
          child: effectiveIcon,
        ),
      );
      if (_hasPrimaryFocus) {
        final focusColor = widget.focusColor ?? effectiveDecoration.focusColor;
        if (focusColor != null) {
          effectiveDecoration = effectiveDecoration.copyWith(
            fillColor: focusColor,
          );
        }
      }
      result = Focus(
        canRequestFocus: _enabled,
        focusNode: focusNode,
        autofocus: widget.autofocus,
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovering = true),
          onExit: (_) => setState(() => _isHovering = false),
          cursor: effectiveMouseCursor,
          child: GestureDetector(
            onTap: _enabled ? _handleTap : null,
            behavior: HitTestBehavior.opaque,
            child: InputDecorator(
              decoration: effectiveDecoration,
              isEmpty: widget._isEmpty,
              isFocused: _hasPrimaryFocus,
              isHovering: _isHovering,
              child: widget.padding == null
                  ? result
                  : Padding(padding: widget.padding!, child: result),
            ),
          ),
        ),
      );
    } else {
      result = InkWell(
        mouseCursor: effectiveMouseCursor,
        onTap: _enabled ? _handleTap : null,
        canRequestFocus: _enabled,
        borderRadius: widget.borderRadius,
        focusNode: focusNode,
        autofocus: widget.autofocus,
        focusColor: widget.focusColor ?? theme.focusColor,
        enableFeedback: false,
        child: widget.padding == null
            ? result
            : Padding(padding: widget.padding!, child: result),
      );
    }

    final childHasButtonSemantic =
        hintIndex != null ||
        (_selectedIndex != null && widget.selectedItemBuilder == null);
    return Semantics(
      button: !childHasButtonSemantic,
      expanded: _isMenuExpanded,
      child: result,
    );
  }
}

/// Form-aware counterpart to [DndDropdownButton].
class DndDropdownButtonFormField<T> extends FormField<T> {
  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final bool barrierDismissible;

  DndDropdownButtonFormField({
    super.key,
    required this.items,
    this.selectedItemBuilder,
    T? value,
    T? initialValue,
    Widget? hint,
    Widget? disabledHint,
    required this.onChanged,
    VoidCallback? onTap,
    int elevation = 8,
    TextStyle? style,
    Widget? icon,
    Color? iconDisabledColor,
    Color? iconEnabledColor,
    double iconSize = 24.0,
    bool isDense = true,
    bool isExpanded = false,
    double? itemHeight,
    Color? focusColor,
    FocusNode? focusNode,
    bool autofocus = false,
    Color? dropdownColor,
    InputDecoration? decoration,
    super.onSaved,
    super.validator,
    super.forceErrorText,
    AutovalidateMode? autovalidateMode,
    double? menuMaxHeight,
    bool? enableFeedback,
    AlignmentGeometry alignment = AlignmentDirectional.centerStart,
    BorderRadius? borderRadius,
    EdgeInsetsGeometry? padding,
    this.barrierDismissible = true,
    MouseCursor? mouseCursor,
    MouseCursor? dropdownMenuItemMouseCursor,
  }) : assert(
         items == null ||
             items.isEmpty ||
             (initialValue == null && value == null) ||
             items
                     .where((item) => item.value == (initialValue ?? value))
                     .length ==
                 1,
         "There should be exactly one item with [DndDropdownButtonFormField]'s "
         'value: ${initialValue ?? value}.',
       ),
       assert(itemHeight == null || itemHeight >= kMinInteractiveDimension),
       decoration = decoration ?? const InputDecoration(),
       super(
         initialValue: initialValue ?? value,
         autovalidateMode: autovalidateMode ?? AutovalidateMode.disabled,
         builder: (field) {
           final state = field as _DndDropdownButtonFormFieldState<T>;
           final effectiveDecoration = (decoration ?? const InputDecoration())
               .applyDefaults(InputDecorationTheme.of(field.context));
           final showSelectedItem =
               items != null &&
               items.where((item) => item.value == state.value).isNotEmpty;
           final isDropdownEnabled =
               onChanged != null && items != null && items.isNotEmpty;
           final decorationHint = effectiveDecoration.hintText != null
               ? Text(effectiveDecoration.hintText!)
               : null;
           final effectiveHint = hint ?? decorationHint;
           final effectiveDisabledHint = disabledHint ?? effectiveHint;
           final hasHint = isDropdownEnabled
               ? effectiveHint != null
               : effectiveHint != null || effectiveDisabledHint != null;
           final isEmpty = !showSelectedItem && !hasHint;
           var resolvedDecoration = effectiveDecoration;
           if (field.errorText != null ||
               effectiveDecoration.hintText != null) {
             resolvedDecoration = resolvedDecoration.copyWith(
               errorText: field.errorText,
               hintText: effectiveDecoration.hintText != null ? '' : null,
             );
           }
           return Focus(
             canRequestFocus: false,
             skipTraversal: true,
             child: DropdownButtonHideUnderline(
               child: DndDropdownButton<T>._formField(
                 items: items,
                 selectedItemBuilder: selectedItemBuilder,
                 value: state.value,
                 hint: effectiveHint,
                 disabledHint: effectiveDisabledHint,
                 onChanged: onChanged == null ? null : state.didChange,
                 onTap: onTap,
                 elevation: elevation,
                 style: style,
                 icon: icon,
                 iconDisabledColor: iconDisabledColor,
                 iconEnabledColor: iconEnabledColor,
                 iconSize: iconSize,
                 isDense: isDense,
                 isExpanded: isExpanded,
                 itemHeight: itemHeight,
                 focusColor: focusColor,
                 focusNode: focusNode,
                 autofocus: autofocus,
                 dropdownColor: dropdownColor,
                 menuMaxHeight: menuMaxHeight,
                 enableFeedback: enableFeedback,
                 alignment: alignment,
                 borderRadius: borderRadius,
                 inputDecoration: resolvedDecoration,
                 isEmpty: isEmpty,
                 padding: padding,
                 barrierDismissible: barrierDismissible,
                 mouseCursor: mouseCursor,
                 dropdownMenuItemMouseCursor: dropdownMenuItemMouseCursor,
               ),
             ),
           );
         },
       );

  final DropdownButtonBuilder? selectedItemBuilder;

  @override
  FormFieldState<T> createState() => _DndDropdownButtonFormFieldState<T>();
}

class _DndDropdownButtonFormFieldState<T> extends FormFieldState<T> {
  DndDropdownButtonFormField<T> get _field =>
      widget as DndDropdownButtonFormField<T>;

  @override
  void didChange(T? value) {
    super.didChange(value);
    _field.onChanged?.call(value);
  }

  @override
  void didUpdateWidget(covariant DndDropdownButtonFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      setValue(widget.initialValue);
    }
  }

  @override
  void reset() {
    super.reset();
    _field.onChanged?.call(value);
  }
}

class _DndDropdownResult<T> {
  final T? result;

  const _DndDropdownResult(this.result);
}

class _DndDropdownRoute<T> extends PopupRoute<_DndDropdownResult<T>> {
  final List<DropdownMenuItem<T>> items;
  final Rect buttonRect;
  final int? selectedIndex;
  final double? itemHeight;
  final double? menuMaxHeight;
  final double? menuWidth;
  final Color? dropdownColor;
  final int elevation;
  final BorderRadius? borderRadius;
  @override
  final bool barrierDismissible;
  @override
  final String? barrierLabel;
  final TextStyle textStyle;
  final bool enableFeedback;
  final MouseCursor? mouseCursor;
  final MouseCursor? dropdownMenuItemMouseCursor;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry? padding;
  final bool reduceMotion;

  _DndDropdownRoute({
    required this.items,
    required this.buttonRect,
    required this.selectedIndex,
    required this.itemHeight,
    required this.menuMaxHeight,
    required this.menuWidth,
    required this.dropdownColor,
    required this.elevation,
    required this.borderRadius,
    required this.barrierDismissible,
    required this.textStyle,
    required this.enableFeedback,
    required this.mouseCursor,
    required this.dropdownMenuItemMouseCursor,
    required this.alignment,
    required this.padding,
    required this.reduceMotion,
    required this.barrierLabel,
  });

  @override
  Color? get barrierColor => null;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : DndMotion.medium;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : DndMotion.short;

  void _dismiss() {
    if (isActive) navigator?.removeRoute(this);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _DndDropdownPage<T>(route: this);
  }
}

class _DndDropdownPage<T> extends StatefulWidget {
  final _DndDropdownRoute<T> route;

  const _DndDropdownPage({required this.route});

  @override
  State<_DndDropdownPage<T>> createState() => _DndDropdownPageState<T>();
}

class _DndDropdownPageState<T> extends State<_DndDropdownPage<T>> {
  final GlobalKey _selectedKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selectedContext = _selectedKey.currentContext;
      if (selectedContext != null) {
        Scrollable.ensureVisible(
          selectedContext,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final theme = Theme.of(context);
    final rowHeight = route.itemHeight ?? _kMenuItemHeight;
    final padding = route.padding?.resolve(Directionality.of(context));
    final textDirection = Directionality.of(context);
    final menuPadding = route.menuWidth == null
        ? _kUnalignedMenuMargin.resolve(textDirection)
        : EdgeInsets.zero;
    final children = <Widget>[
      for (var i = 0; i < route.items.length; i++)
        _DndDropdownItem<T>(
          key: i == route.selectedIndex ? _selectedKey : null,
          item: route.items[i],
          selected: i == route.selectedIndex,
          autofocus: i == route.selectedIndex && route.items[i].enabled,
          itemHeight: rowHeight,
          textStyle: route.textStyle,
          alignment: route.alignment,
          padding: padding,
          enableFeedback: route.enableFeedback,
          mouseCursor: route.dropdownMenuItemMouseCursor,
          onSelected: () {
            route.items[i].onTap?.call();
            Navigator.of(context).pop(_DndDropdownResult(route.items[i].value));
          },
        ),
    ];
    final menu = Material(
      color: route.dropdownColor ?? theme.canvasColor,
      elevation: route.elevation.toDouble(),
      borderRadius: route.borderRadius ?? BorderRadius.circular(2),
      clipBehavior: Clip.antiAlias,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: route.menuMaxHeight ?? double.infinity,
        ),
        child: ListView(
          controller: _scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: children,
        ),
      ),
    );
    final animatedMenu = AnimatedBuilder(
      animation: widget.route.animation!,
      child: menu,
      builder: (context, child) {
        if (route.reduceMotion) return child!;
        final animation = widget.route.animation!;
        final curve = animation.status == AnimationStatus.reverse
            ? DndMotion.emphasizedAccelerate
            : DndMotion.emphasizedCurve;
        final t = curve.transform(animation.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.94 + 0.06 * t,
            alignment: AlignmentDirectional.topStart,
            child: child,
          ),
        );
      },
    );
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      removeLeft: true,
      removeRight: true,
      child: CustomSingleChildLayout(
        delegate: _DndDropdownLayout<T>(
          route: route,
          buttonRect: route.buttonRect,
          textDirection: textDirection,
          menuWidth: route.menuWidth,
          rowHeight: rowHeight,
          horizontalInset: menuPadding.horizontal,
        ),
        child: animatedMenu,
      ),
    );
  }
}

class _DndDropdownItem<T> extends StatelessWidget {
  final DropdownMenuItem<T> item;
  final bool selected;
  final bool autofocus;
  final double itemHeight;
  final TextStyle textStyle;
  final AlignmentGeometry alignment;
  final EdgeInsets? padding;
  final bool enableFeedback;
  final MouseCursor? mouseCursor;
  final VoidCallback onSelected;

  const _DndDropdownItem({
    super.key,
    required this.item,
    required this.selected,
    required this.autofocus,
    required this.itemHeight,
    required this.textStyle,
    required this.alignment,
    required this.padding,
    required this.enableFeedback,
    required this.mouseCursor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget child = item.child;
    if (padding != null) child = Padding(padding: padding!, child: child);
    child = SizedBox(
      height: itemHeight,
      child: Align(alignment: alignment, child: child),
    );
    final enabled = item.enabled;
    if (enabled) {
      child = InkWell(
        autofocus: autofocus,
        enableFeedback: enableFeedback,
        mouseCursor: mouseCursor ?? WidgetStateMouseCursor.adaptiveClickable,
        onTap: onSelected,
        child: selected
            ? Ink(color: theme.focusColor.withValues(alpha: 0.12), child: child)
            : child,
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: DefaultTextStyle(
        style: textStyle,
        child: FadeTransition(
          opacity: const AlwaysStoppedAnimation<double>(1),
          child: child,
        ),
      ),
    );
  }
}

class _DndDropdownLayout<T> extends SingleChildLayoutDelegate {
  final _DndDropdownRoute<T> route;
  final Rect buttonRect;
  final TextDirection textDirection;
  final double? menuWidth;
  final double rowHeight;
  final double horizontalInset;

  _DndDropdownLayout({
    required this.route,
    required this.buttonRect,
    required this.textDirection,
    required this.menuWidth,
    required this.rowHeight,
    required this.horizontalInset,
  });

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    var maxHeight = math.max(0.0, constraints.maxHeight - 2 * _kMenuItemHeight);
    if (route.menuMaxHeight != null && route.menuMaxHeight! <= maxHeight) {
      maxHeight = route.menuMaxHeight!;
    }
    final width = math.min(
      constraints.maxWidth,
      math.max(0.0, (menuWidth ?? buttonRect.width) - horizontalInset),
    );
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final selectedIndex = route.selectedIndex ?? 0;
    final paddingTop = 8.0;
    final selectedCenter =
        paddingTop + selectedIndex * rowHeight + rowHeight / 2;
    final preferredTop = buttonRect.center.dy - selectedCenter;
    final maxTop = math.max(0.0, size.height - childSize.height);
    final top = preferredTop.clamp(0.0, maxTop).toDouble();
    final left = switch (textDirection) {
      TextDirection.rtl => (buttonRect.right - childSize.width).clamp(
        0.0,
        math.max(0.0, size.width - childSize.width),
      ),
      TextDirection.ltr => buttonRect.left.clamp(
        0.0,
        math.max(0.0, size.width - childSize.width),
      ),
    };
    return Offset(left.toDouble(), top);
  }

  @override
  bool shouldRelayout(_DndDropdownLayout<T> oldDelegate) =>
      buttonRect != oldDelegate.buttonRect ||
      textDirection != oldDelegate.textDirection ||
      menuWidth != oldDelegate.menuWidth ||
      rowHeight != oldDelegate.rowHeight ||
      horizontalInset != oldDelegate.horizontalInset;
}
