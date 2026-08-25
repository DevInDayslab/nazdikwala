import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_url_resolver.dart';

/// Loads API media (Bearer-protected) and external URLs for shop branding.
class ResolvedShopImage extends ConsumerStatefulWidget {
  const ResolvedShopImage({
    super.key,
    required this.source,
    required this.fit,
    this.fallback = const SizedBox.shrink(),
  });

  final String source;
  final BoxFit fit;
  final Widget fallback;

  @override
  ConsumerState<ResolvedShopImage> createState() => _ResolvedShopImageState();
}

class _ResolvedShopImageState extends ConsumerState<ResolvedShopImage> {
  Uint8List? _bytes;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ResolvedShopImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _bytes = null;
      _error = null;
      _load();
    }
  }

  Future<void> _load() async {
    final resolved = ApiUrlResolver.resolve(widget.source) ?? widget.source;
    if (!resolved.startsWith('http')) {
      setState(() => _error = StateError('Invalid image URL'));
      return;
    }

    try {
      final client = ref.read(apiClientProvider);
      final bytes = await client.getBytes(resolved);
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _error = null;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: widget.fit);
    }
    if (_error != null) {
      return widget.fallback;
    }
    return widget.fallback;
  }
}
