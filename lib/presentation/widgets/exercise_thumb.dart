import 'dart:async';
import 'package:flutter/material.dart';

/// Miniatura de un ejercicio.
///
/// La imagen fija solo se pide si la cápsula se queda un momento a la vista.
/// Con [playing] encendido (lista quieta) y la cápsula dentro de la pantalla,
/// carga el GIF y lo mueve; al volver a deslizar se congela en su fotograma.
class ExerciseThumb extends StatefulWidget {
  final String? url;
  final String? gifUrl;
  final ValueNotifier<bool>? playing;
  const ExerciseThumb({super.key, required this.url, this.gifUrl, this.playing});

  static const settle = Duration(milliseconds: 160);

  @override
  State<ExerciseThumb> createState() => _ExerciseThumbState();
}

class _ExerciseThumbState extends State<ExerciseThumb> {
  // Las ya cargadas salen al instante al volver atrás.
  static final Set<String> _loaded = {};
  Timer? _timer;
  bool _show = false;
  bool _gifRequested = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _schedule();
    widget.playing?.addListener(_onPlaying);
    // Las que aparecen con la lista ya quieta (al abrir o filtrar).
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPlaying());
  }

  @override
  void didUpdateWidget(ExerciseThumb old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing) {
      old.playing?.removeListener(_onPlaying);
      widget.playing?.addListener(_onPlaying);
    }
    if (old.url != widget.url) {
      _forgetGif(old.gifUrl);
      _gifRequested = false;
      _schedule();
    }
  }

  void _onPlaying() {
    if (!mounted || widget.gifUrl == null) return;
    final play = (widget.playing?.value ?? false) && _onScreen();
    if (play == _playing) return;
    setState(() {
      _playing = play;
      if (play) _gifRequested = true;
    });
  }

  /// La lista construye también cápsulas algo fuera de la pantalla.
  bool _onScreen() {
    final box = context.findRenderObject() as RenderBox?;
    final list = Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (box == null || list == null || !box.attached || !box.hasSize) return false;
    final center = list.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
    return center.dy > 0 && center.dy < list.size.height;
  }

  void _schedule() {
    _timer?.cancel();
    _show = _loaded.contains(widget.url);
    if (_show || widget.url == null) return;
    _timer = Timer(ExerciseThumb.settle, () {
      if (mounted) setState(() => _show = true);
    });
  }

  /// Un GIF ocupa memoria mientras esté en la caché; el navegador guarda copia.
  void _forgetGif(String? url) {
    if (_gifRequested && url != null) NetworkImage(url).evict();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.playing?.removeListener(_onPlaying);
    _forgetGif(widget.gifUrl);
    super.dispose();
  }

  static const _placeholder =
      Center(child: Icon(Icons.fitness_center, color: Color(0xFF94A3B8), size: 20));

  @override
  Widget build(BuildContext context) {
    if (!_show || widget.url == null) return _placeholder;
    final still = Image.network(
      widget.url!,
      fit: BoxFit.cover,
      cacheWidth: 160,
      gaplessPlayback: true,
      frameBuilder: (_, child, frame, __) {
        if (frame == null) return _placeholder;
        _loaded.add(widget.url!);
        return child;
      },
      errorBuilder: (_, __, ___) => _placeholder,
    );
    if (!_gifRequested || MediaQuery.of(context).disableAnimations) return still;
    // También se para si hay una ventana encima.
    final play = _playing && (ModalRoute.isCurrentOf(context) ?? true);
    return RepaintBoundary(
      child: TickerMode(
        enabled: play,
        child: Image.network(
          widget.gifUrl!,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          frameBuilder: (_, child, frame, __) => frame == null ? still : child,
          errorBuilder: (_, __, ___) => still,
        ),
      ),
    );
  }
}
