import 'dart:math' as math;

import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const double _kMenuItemHeight = kMinInteractiveDimension;
const double _kDenseButtonHeight = 24.0;
const double _kMenuVerticalPadding = 8.0;
const double _kMenuGap = 4.0;
const EdgeInsets _kUnalignedButtonPadding = EdgeInsets.zero;

/// Provides the rectangle, in global coordinates, that anchored dropdown menus
/// must stay inside. Dialogs can wrap their content in [DndDropdownBounds] so
/// menus open over the dialog instead of escaping into the surrounding page.
class DndDropdownBoundsScope extends InheritedWidget {
  final Rect? Function() boundsProvider;

  const DndDropdownBoundsScope({
    super.key,
    required this.boundsProvider,
    required super.child,
  });

  static Rect? maybeBoundsOf(BuildContext context) {
    final scope = context
        .getInheritedWidgetOfExactType<DndDropdownBoundsScope>();
    return scope?.boundsProvider();
  }

  @override
  bool updateShouldNotify(DndDropdownBoundsScope oldWidget) => false;
}

/// Measures its child and exposes that area to [DndDropdownButton] menus.
class DndDropdownBounds extends StatefulWidget {
  final Widget child;

  const DndDropdownBounds({super.key, required this.child});

  @override
  State<DndDropdownBounds> createState() => _DndDropdownBoundsState();
}

class _DndDropdownBoundsState extends State<DndDropdownBounds> {
  final GlobalKey _boundsKey = GlobalKey();

  Rect? _readBounds() {
    final renderObject = _boundsKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  @override
  Widget build(BuildContext context) {
    return DndDropdownBoundsScope(
      boundsProvider: _readBounds,
      child: SizedBox(key: _boundsKey, child: widget.child),
    );
  }
}

/// Material dropdown trigger with an anchored scale+fade menu panel.
///
/// Mirrors the `DropdownButton` API and visuals while applying the app's
/// Material 3 anchored menu motion and reduced-motion behavior. The menu is
/// rendered through an [OverlayPortal] instead of a navigator route, so it
/// stays attached to its trigger and does not open a separate overlay layer.
class DndDropdownButton<T> extends StatefulWidget {
  final List<DropdownMenuItem<T>>? items;
  final DropdownButtonBuilder? selectedItemBuilder;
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

  @override
  State<DndDropdownButton<T>> createState() => _DndDropdownButtonState<T>();
}

class _DndDropdownButtonState<T> extends State<DndDropdownButton<T>>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _anchorKey = GlobalKey();

  int? _selectedIndex;
  Orientation? _lastOrientation;
  FocusNode? _internalNode;
  bool _isHovering = false;
  bool _hasPrimaryFocus = false;
  bool _isMenuExpanded = false;
  late final AnimationController _menuAnimation;

  FocusNode get focusNode => widget.focusNode ?? _internalNode!;

  @override
  void initState() {
    super.initState();
    _updateSelectedIndex();
    if (widget.focusNode == null) {
      _internalNode = FocusNode(debugLabel: '${widget.runtimeType}');
    }
    focusNode.addListener(_handleFocusChanged);
    _menuAnimation = AnimationController(
      vsync: this,
      duration: DndMotion.medium,
      reverseDuration: DndMotion.short,
      value: 0,
    )..addStatusListener(_handleMenuAnimationStatus);
  }

  @override
  void dispose() {
    _menuAnimation.removeStatusListener(_handleMenuAnimationStatus);
    _menuAnimation.dispose();
    focusNode.removeListener(_handleFocusChanged);
    _internalNode?.dispose();
    super.dispose();
  }

  void _handleMenuAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        _portalController.isShowing &&
        mounted) {
      setState(() {
        _isMenuExpanded = false;
        _portalController.hide();
      });
    }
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
    if (!_enabled && _isMenuExpanded) {
      _closeMenu(immediate: true, restoreFocus: false);
    }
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
    if (_isMenuExpanded) {
      _closeMenu();
      return;
    }
    final reduceMotion = DndMotion.reduceMotion(context);
    _menuAnimation.duration = reduceMotion ? Duration.zero : DndMotion.medium;
    _menuAnimation.reverseDuration = reduceMotion
        ? Duration.zero
        : DndMotion.short;
    focusNode.requestFocus();
    widget.onTap?.call();
    setState(() {
      _isMenuExpanded = true;
      _portalController.show();
    });
    if (reduceMotion) {
      _menuAnimation.value = 1;
    } else {
      _menuAnimation.forward(from: 0);
    }
  }

  void _closeMenu({bool immediate = false, bool restoreFocus = true}) {
    if (!_isMenuExpanded && !_portalController.isShowing) return;
    final reduceMotion = DndMotion.reduceMotion(context);
    if (mounted) {
      setState(() => _isMenuExpanded = false);
    }
    if (restoreFocus) focusNode.requestFocus();
    if (immediate || reduceMotion) {
      _menuAnimation.stop();
      _menuAnimation.value = 0;
      if (_portalController.isShowing) {
        if (mounted) {
          setState(_portalController.hide);
        } else {
          _portalController.hide();
        }
      }
      return;
    }
    _menuAnimation.reverse();
  }

  void _handleSelected(T? value) {
    _closeMenu();
    widget.onChanged?.call(value);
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

  Widget _buildOverlay(BuildContext overlayContext) {
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final anchorBox =
        _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlayBox == null || anchorBox == null || !anchorBox.hasSize) {
      return const SizedBox.shrink();
    }

    final anchorGlobal = anchorBox.localToGlobal(Offset.zero) & anchorBox.size;
    final anchor =
        overlayBox.globalToLocal(anchorGlobal.topLeft) & anchorBox.size;
    final viewport = Offset.zero & overlayBox.size;

    var bounds = viewport;
    final scopeBounds = DndDropdownBoundsScope.maybeBoundsOf(context);
    if (scopeBounds != null) {
      final localBounds =
          overlayBox.globalToLocal(scopeBounds.topLeft) & scopeBounds.size;
      final intersected = localBounds.intersect(viewport);
      if (!intersected.isEmpty) bounds = intersected;
    }

    final rowHeight = widget.itemHeight ?? _kMenuItemHeight;
    final items = widget.items ?? const [];
    final textDirection = Directionality.of(context);
    final reduceMotion = DndMotion.reduceMotion(context);
    final menu = _DndDropdownMenu<T>(
      items: items,
      key: const ValueKey('dnd-dropdown-menu-widget'),
      selectedIndex: _selectedIndex,
      itemHeight: rowHeight,
      textStyle: _textStyle ?? const TextStyle(),
      alignment: widget.alignment,
      padding: widget.padding,
      enableFeedback: widget.enableFeedback ?? true,
      mouseCursor: widget.dropdownMenuItemMouseCursor,
      dropdownColor: widget.dropdownColor,
      elevation: widget.elevation,
      borderRadius: widget.borderRadius,
      menuMaxHeight: widget.menuMaxHeight,
      reduceMotion: reduceMotion,
      animation: _menuAnimation,
      onSelected: _handleSelected,
      onDismiss: _closeMenu,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        ModalBarrier(
          dismissible: widget.barrierDismissible,
          onDismiss: widget.barrierDismissible ? _closeMenu : null,
          color: Colors.transparent,
          semanticsLabel: MaterialLocalizations.of(context)
              .modalBarrierDismissLabel,
          barrierSemanticsDismissible: widget.barrierDismissible,
        ),
        CustomSingleChildLayout(
          delegate: _DndDropdownLayout(
            anchor: anchor,
            bounds: bounds,
            textDirection: textDirection,
            menuWidth: widget.menuWidth,
            menuMaxHeight: widget.menuMaxHeight,
            rowHeight: rowHeight,
            itemCount: items.length,
          ),
          child: menu,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final newOrientation = _orientation(context);
    _lastOrientation ??= newOrientation;
    if (_lastOrientation != newOrientation) {
      _lastOrientation = newOrientation;
      if (_isMenuExpanded) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _closeMenu(immediate: true, restoreFocus: false);
        });
      }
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
      child: PopScope(
        canPop: !_isMenuExpanded,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _isMenuExpanded) _closeMenu();
        },
        child: OverlayPortal(
          controller: _portalController,
          overlayChildBuilder: _buildOverlay,
          child: SizedBox(key: _anchorKey, child: result),
        ),
      ),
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

class _DndDropdownMenu<T> extends StatefulWidget {
  final List<DropdownMenuItem<T>> items;
  final int? selectedIndex;
  final double itemHeight;
  final TextStyle textStyle;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry? padding;
  final bool enableFeedback;
  final MouseCursor? mouseCursor;
  final Color? dropdownColor;
  final int elevation;
  final BorderRadius? borderRadius;
  final double? menuMaxHeight;
  final bool reduceMotion;
  final Animation<double> animation;
  final ValueChanged<T?> onSelected;
  final VoidCallback onDismiss;

  const _DndDropdownMenu({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.itemHeight,
    required this.textStyle,
    required this.alignment,
    required this.padding,
    required this.enableFeedback,
    required this.mouseCursor,
    required this.dropdownColor,
    required this.elevation,
    required this.borderRadius,
    required this.menuMaxHeight,
    required this.reduceMotion,
    required this.animation,
    required this.onSelected,
    required this.onDismiss,
  });

  @override
  State<_DndDropdownMenu<T>> createState() => _DndDropdownMenuState<T>();
}

class _DndDropdownMenuState<T> extends State<_DndDropdownMenu<T>> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'DndDropdownMenu');
  final ScrollController _scrollController = ScrollController();
  late List<GlobalKey> _itemKeys;
  int? _highlightedIndex;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    _highlightedIndex =
        widget.selectedIndex ??
        widget.items.indexed
            .where((entry) => entry.$2.enabled)
            .map((entry) => entry.$1)
            .firstOrNull;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      _ensureHighlightedVisible(animate: false);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _ensureHighlightedVisible({bool animate = true}) {
    final index = _highlightedIndex;
    if (index == null || index >= _itemKeys.length) return;
    final context = _itemKeys[index].currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: animate ? DndMotion.short : Duration.zero,
    );
  }

  void _moveHighlight(int delta) {
    if (widget.items.isEmpty) return;
    var index = _highlightedIndex ?? 0;
    for (var step = 0; step < widget.items.length; step++) {
      index = (index + delta + widget.items.length) % widget.items.length;
      if (widget.items[index].enabled) {
        setState(() => _highlightedIndex = index);
        _ensureHighlightedVisible();
        return;
      }
    }
  }

  void _selectHighlighted() {
    final index = _highlightedIndex;
    if (index == null || index >= widget.items.length) return;
    final item = widget.items[index];
    if (!item.enabled) return;
    item.onTap?.call();
    widget.onSelected(item.value);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _selectHighlighted();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final textDirection = Directionality.of(context);
    final resolvedPadding = widget.padding?.resolve(textDirection);
    final menu = Material(
      key: const ValueKey('dnd-dropdown-menu'),
      color: widget.dropdownColor ?? p.cardElevated,
      elevation: widget.elevation.toDouble(),
      shape: RoundedRectangleBorder(
        borderRadius:
            widget.borderRadius ?? BorderRadius.circular(DndRadius.md),
        side: BorderSide(
          color: p.gold.withValues(alpha: p.isDark ? 0.28 : 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: widget.menuMaxHeight ?? double.infinity,
        ),
        child: ListView(
          controller: _scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: _kMenuVerticalPadding),
          children: [
            for (var i = 0; i < widget.items.length; i++)
              KeyedSubtree(
                key: _itemKeys[i],
                child: _DndDropdownItem<T>(
                  item: widget.items[i],
                  selected: i == widget.selectedIndex,
                  highlighted: i == _highlightedIndex,
                  itemHeight: widget.itemHeight,
                  textStyle: widget.textStyle,
                  alignment: widget.alignment,
                  padding: resolvedPadding,
                  enableFeedback: widget.enableFeedback,
                  mouseCursor: widget.mouseCursor,
                  onHighlighted: () {
                    if (_highlightedIndex != i && widget.items[i].enabled) {
                      setState(() => _highlightedIndex = i);
                    }
                  },
                  onSelected: () {
                    final item = widget.items[i];
                    item.onTap?.call();
                    widget.onSelected(item.value);
                  },
                ),
              ),
          ],
        ),
      ),
    );

    final animatedMenu = widget.reduceMotion
        ? menu
        : AnimatedBuilder(
            animation: widget.animation,
            child: menu,
            builder: (context, child) {
              final curve = widget.animation.status == AnimationStatus.reverse
                  ? DndMotion.emphasizedAccelerate
                  : DndMotion.emphasizedCurve;
              final t = curve.transform(widget.animation.value.clamp(0.0, 1.0));
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.96 + 0.04 * t,
                  alignment: AlignmentDirectional.topCenter,
                  child: child,
                ),
              );
            },
          );

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        removeLeft: true,
        removeRight: true,
        child: animatedMenu,
      ),
    );
  }
}

class _DndDropdownItem<T> extends StatelessWidget {
  final DropdownMenuItem<T> item;
  final bool selected;
  final bool highlighted;
  final double itemHeight;
  final TextStyle textStyle;
  final AlignmentGeometry alignment;
  final EdgeInsets? padding;
  final bool enableFeedback;
  final MouseCursor? mouseCursor;
  final VoidCallback onHighlighted;
  final VoidCallback onSelected;

  const _DndDropdownItem({
    required this.item,
    required this.selected,
    required this.highlighted,
    required this.itemHeight,
    required this.textStyle,
    required this.alignment,
    required this.padding,
    required this.enableFeedback,
    required this.mouseCursor,
    required this.onHighlighted,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final enabled = item.enabled;
    final effectivePadding =
        padding ?? const EdgeInsets.symmetric(horizontal: 14);
    Widget child = Padding(padding: effectivePadding, child: item.child);
    child = SizedBox(
      height: itemHeight,
      child: Align(alignment: alignment, child: child),
    );
    if (enabled) {
      child = InkWell(
        enableFeedback: enableFeedback,
        mouseCursor: mouseCursor ?? WidgetStateMouseCursor.adaptiveClickable,
        onTap: onSelected,
        onHover: (hovering) {
          if (hovering) onHighlighted();
        },
        child: highlighted
            ? Ink(color: p.gold.withValues(alpha: 0.12), child: child)
            : child,
      );
    } else {
      child = Opacity(opacity: 0.45, child: IgnorePointer(child: child));
    }
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: DefaultTextStyle(
        style: selected
            ? textStyle.copyWith(color: p.gold, fontWeight: FontWeight.w600)
            : textStyle,
        child: child,
      ),
    );
  }
}

class _DndDropdownLayout extends SingleChildLayoutDelegate {
  final Rect anchor;
  final Rect bounds;
  final TextDirection textDirection;
  final double? menuWidth;
  final double? menuMaxHeight;
  final double rowHeight;
  final int itemCount;

  const _DndDropdownLayout({
    required this.anchor,
    required this.bounds,
    required this.textDirection,
    required this.menuWidth,
    required this.menuMaxHeight,
    required this.rowHeight,
    required this.itemCount,
  });

  double get _naturalHeight {
    final estimate = itemCount * rowHeight + _kMenuVerticalPadding * 2;
    return menuMaxHeight == null
        ? estimate
        : math.min(estimate, menuMaxHeight!);
  }

  bool get _opensAbove {
    final below = math.max(0.0, bounds.bottom - anchor.bottom - _kMenuGap);
    final above = math.max(0.0, anchor.top - bounds.top - _kMenuGap);
    return _naturalHeight > below && above > below;
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final availableWidth = math.max(0.0, bounds.width);
    final desiredWidth = menuWidth ?? anchor.width;
    final width = math.min(availableWidth, math.max(0.0, desiredWidth));
    final sideSpace = _opensAbove
        ? math.max(0.0, anchor.top - bounds.top - _kMenuGap)
        : math.max(0.0, bounds.bottom - anchor.bottom - _kMenuGap);
    var maxHeight = sideSpace;
    if (menuMaxHeight != null) maxHeight = math.min(maxHeight, menuMaxHeight!);
    maxHeight = math.min(maxHeight, constraints.maxHeight);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      minHeight: 0,
      maxHeight: math.max(0.0, maxHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxLeft = math.max(bounds.left, bounds.right - childSize.width);
    final left = switch (textDirection) {
      TextDirection.rtl => (anchor.right - childSize.width).clamp(
        bounds.left,
        maxLeft,
      ),
      TextDirection.ltr => anchor.left.clamp(bounds.left, maxLeft),
    };
    final preferredTop = _opensAbove
        ? anchor.top - _kMenuGap - childSize.height
        : anchor.bottom + _kMenuGap;
    final maxTop = math.max(bounds.top, bounds.bottom - childSize.height);
    final top = preferredTop.clamp(bounds.top, maxTop);
    return Offset(left.toDouble(), top.toDouble());
  }

  @override
  bool shouldRelayout(_DndDropdownLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      bounds != oldDelegate.bounds ||
      textDirection != oldDelegate.textDirection ||
      menuWidth != oldDelegate.menuWidth ||
      menuMaxHeight != oldDelegate.menuMaxHeight ||
      rowHeight != oldDelegate.rowHeight ||
      itemCount != oldDelegate.itemCount;
}
