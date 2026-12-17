import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui_web' as ui_web;
import 'dart:html' as html;

class _WebImageTapSlot {
  int owner = 0;
  VoidCallback? tap;
}

final _webImageTaps = <String, _WebImageTapSlot>{};

void _ensureMontserratForOverlay() {
  if (html.document.getElementById('agremate-montserrat-overlay') != null) {
    return;
  }
  final style = html.StyleElement()
    ..id = 'agremate-montserrat-overlay'
    ..text = '''
@font-face {
  font-family: 'Montserrat';
  src: url('assets/fonts/Montserrat-VariableFont_wght.ttf') format('truetype-variations'),
       url('assets/assets/fonts/Montserrat-VariableFont_wght.ttf') format('truetype-variations');
  font-weight: 100 900;
  font-style: normal;
}
''';
  html.document.head?.append(style);
}

class WebNetworkImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final WidgetBuilder? loadingWidget;
  final WidgetBuilder? errorWidget;
  final VoidCallback? onTap;
  final String viewIdSuffix;
  final bool grey;
  final String? overlayText;
  final bool overlayCompact;
  final bool overlayHotDeal;
  final bool overlayPendingConfirmation;

  const WebNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.loadingWidget,
    this.errorWidget,
    this.onTap,
    this.viewIdSuffix = '',
    this.grey = false,
    this.overlayText,
    this.overlayCompact = false,
    this.overlayHotDeal = false,
    this.overlayPendingConfirmation = false,
  });

  @override
  State<WebNetworkImage> createState() => _WebNetworkImageState();
}

class _WebNetworkImageState extends State<WebNetworkImage> {
  String? _viewId;
  late final int _owner = identityHashCode(this);

  String _makeViewId() {
    return 'web-image-${widget.url.hashCode}-${widget.viewIdSuffix}'
        '${widget.onTap == null ? '-pass' : '-tap'}${widget.grey ? '-grey' : ''}'
        '${(widget.overlayText ?? '').isEmpty ? '' : '-ov${widget.overlayText.hashCode}'}'
        '${widget.overlayHotDeal ? '-hd' : ''}'
        '${widget.overlayPendingConfirmation ? '-pc' : ''}';
  }

  void _bindTap(String viewId) {
    _viewId = viewId;
    if (widget.onTap == null) {
      final slot = _webImageTaps[viewId];
      if (slot != null && slot.owner == _owner) {
        slot.tap = null;
      }
      return;
    }
    final slot = _webImageTaps.putIfAbsent(viewId, _WebImageTapSlot.new);
    slot.owner = _owner;
    slot.tap = () {
      if (!mounted) return;
      widget.onTap?.call();
    };
  }

  @override
  void dispose() {
    final id = _viewId;
    if (id != null) {
      final slot = _webImageTaps[id];
      if (slot != null && slot.owner == _owner) {
        slot.tap = null;
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      Widget image = Image.network(
        widget.url,
        fit: widget.fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return widget.loadingWidget?.call(context) ??
              const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (context, error, stackTrace) {
          return widget.errorWidget?.call(context) ??
              const Center(child: Icon(Icons.broken_image));
        },
      );
      if (widget.grey) {
        image = ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.2126, 0.7152, 0.0722, 0, 0,
            0.2126, 0.7152, 0.0722, 0, 0,
            0.2126, 0.7152, 0.0722, 0, 0,
            0, 0, 0, 1, 0,
          ]),
          child: image,
        );
      }
      if (widget.onTap == null) return image;
      return GestureDetector(onTap: widget.onTap, child: image);
    }

    final String viewId = _makeViewId();
    _bindTap(viewId);
    try {
      ui_web.platformViewRegistry.registerViewFactory(viewId, (int _) {
        final box = html.DivElement()
          ..style.position = 'relative'
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.overflow = 'hidden'
          ..style.pointerEvents = widget.onTap == null ? 'none' : 'auto'
          ..style.cursor = widget.onTap == null ? 'default' : 'pointer';
        if (widget.grey) box.style.filter = 'grayscale(1)';
        final img = html.ImageElement()
          ..src = widget.url
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.objectFit = widget.fit == BoxFit.contain ? 'contain' : 'cover'
          ..style.pointerEvents = 'none'
          ..style.display = 'block';
        if (widget.grey) img.style.filter = 'grayscale(1)';
        box.append(img);
        final overlay = (widget.overlayText ?? '').trim();
        if (overlay.isNotEmpty) {
          _ensureMontserratForOverlay();
          final compact = widget.overlayCompact;
          final badge = html.DivElement()
            ..text = overlay
            ..style.position = 'absolute'
            ..style.left = compact ? '8px' : '12px'
            ..style.bottom = compact ? '8px' : '12px'
            ..style.maxWidth = compact ? 'calc(100% - 16px)' : 'calc(100% - 24px)'
            ..style.overflow = 'hidden'
            ..style.textOverflow = 'ellipsis'
            ..style.whiteSpace = 'nowrap'
            ..style.padding = compact ? '5px 8px' : '7px 12px'
            ..style.backgroundColor = '#1F6FE5'
            ..style.color = '#ffffff'
            ..style.fontFamily = 'Montserrat'
            ..style.fontSize = '13px'
            ..style.fontWeight = '700'
            ..style.lineHeight = '1.2'
            ..style.letterSpacing = '0'
            ..style.borderRadius = '20px'
            ..style.boxSizing = 'border-box'
            ..style.pointerEvents = 'none'
            ..style.zIndex = '2';
          box.append(badge);
        }
        if (widget.overlayPendingConfirmation) {
          _ensureMontserratForOverlay();
          final compact = widget.overlayCompact;
          final pending = html.DivElement()
            ..text = 'Pending Confirmation'
            ..style.position = 'absolute'
            ..style.top = compact ? '8px' : '10px'
            ..style.left = compact ? '8px' : '10px'
            ..style.maxWidth = compact ? 'calc(100% - 16px)' : 'calc(100% - 24px)'
            ..style.overflow = 'hidden'
            ..style.textOverflow = 'ellipsis'
            ..style.whiteSpace = 'nowrap'
            ..style.padding = '4px 10px'
            ..style.backgroundColor = '#F3F4F6'
            ..style.color = '#4B5563'
            ..style.fontFamily = 'Montserrat'
            ..style.fontSize = '11px'
            ..style.fontWeight = '700'
            ..style.lineHeight = '1.2'
            ..style.border = '1px solid #D1D5DB'
            ..style.borderRadius = '8px'
            ..style.boxSizing = 'border-box'
            ..style.pointerEvents = 'none'
            ..style.zIndex = '3';
          box.append(pending);
        }
        if (widget.overlayHotDeal) {
          _ensureMontserratForOverlay();
          final compact = widget.overlayCompact;
          final hotDeal = html.DivElement()
            ..style.position = 'absolute'
            ..style.top = compact ? '8px' : '10px'
            ..style.right = compact ? '8px' : '10px'
            ..style.display = 'flex'
            ..style.alignItems = 'center'
            ..style.padding = '4px 8px'
            ..style.backgroundColor = '#FFF1F0'
            ..style.borderRadius = '20px'
            ..style.boxSizing = 'border-box'
            ..style.pointerEvents = 'none'
            ..style.zIndex = '3';
          final flame = html.SpanElement()
            ..text = '🔥'
            ..style.fontSize = '12px'
            ..style.lineHeight = '1'
            ..style.marginRight = '4px';
          final label = html.SpanElement()
            ..text = 'Hot Deal'
            ..style.fontFamily = 'Montserrat'
            ..style.fontSize = '11px'
            ..style.fontWeight = '800'
            ..style.color = '#E53935'
            ..style.lineHeight = '1.2'
            ..style.whiteSpace = 'nowrap';
          hotDeal.append(flame);
          hotDeal.append(label);
          box.append(hotDeal);
        }
        if (widget.onTap != null) {
          box.onClick.listen((event) {
            event.preventDefault();
            event.stopPropagation();
            _webImageTaps[viewId]?.tap?.call();
          });
        }
        return box;
      });
    } catch (_) {}

    final view = HtmlElementView(viewType: viewId);
    if (widget.onTap == null) {
      return IgnorePointer(child: view);
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (!mounted) return;
          widget.onTap?.call();
        },
        behavior: HitTestBehavior.opaque,
        child: view,
      ),
    );
  }
}

void showWebImagePreview(String url) {
  final overlay = html.DivElement()
    ..style.position = 'fixed'
    ..style.left = '0'
    ..style.top = '0'
    ..style.width = '100%'
    ..style.height = '100%'
    ..style.boxSizing = 'border-box'
    ..style.padding = '24px'
    ..style.backgroundColor = 'rgba(15, 23, 42, 0.45)'
    ..style.zIndex = '2147483647'
    ..style.display = 'flex'
    ..style.alignItems = 'center'
    ..style.justifyContent = 'center';
  final frame = html.DivElement()
    ..style.position = 'relative'
    ..style.display = 'inline-block'
    ..style.maxWidth = '100%'
    ..style.backgroundColor = '#ffffff'
    ..style.borderRadius = '12px'
    ..style.padding = '8px'
    ..style.boxShadow = '0 8px 28px rgba(0,0,0,0.18)';
  final img = html.ImageElement()
    ..src = url
    ..style.display = 'block'
    ..style.maxWidth = '86vw'
    ..style.maxHeight = '80vh'
    ..style.width = 'auto'
    ..style.height = 'auto'
    ..style.objectFit = 'contain'
    ..style.borderRadius = '8px';
  final close = html.ButtonElement()
    ..text = '×'
    ..style.position = 'absolute'
    ..style.top = '14px'
    ..style.right = '14px'
    ..style.width = '32px'
    ..style.height = '32px'
    ..style.padding = '0'
    ..style.border = 'none'
    ..style.borderRadius = '50%'
    ..style.backgroundColor = 'rgba(0,0,0,0.7)'
    ..style.color = '#ffffff'
    ..style.fontSize = '22px'
    ..style.lineHeight = '30px'
    ..style.cursor = 'pointer';
  void remove() => overlay.remove();
  close.onClick.listen((event) {
    event.stopPropagation();
    remove();
  });
  overlay.onClick.listen((event) {
    if (event.target == overlay) remove();
  });
  frame.append(img);
  frame.append(close);
  overlay.append(frame);
  html.document.body?.append(overlay);
}

Future<void> downloadFileWeb(String url, String filename) async {
  if (kIsWeb) {
    try {
      final request = await html.HttpRequest.request(
        url,
        method: 'GET',
        responseType: 'blob',
      );
      final blob = request.response as html.Blob;
      final objectUrl = html.Url.createObjectUrlFromBlob(blob);
      
      final anchorElement = html.AnchorElement(href: objectUrl)
        ..setAttribute("download", filename)
        ..style.display = 'none';
      
      html.document.body?.children.add(anchorElement);
      anchorElement.click();
      html.document.body?.children.remove(anchorElement);
      html.Url.revokeObjectUrl(objectUrl);
    } catch (e) {
      html.window.open(url, '_blank');
    }
  }
}
