import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'app/theme/app_colors.dart';
import 'app/theme/app_theme.dart';
import 'core/providers/journal_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: ShiguangjiApp()));
}

class ShiguangjiApp extends ConsumerWidget {
  const ShiguangjiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: '拾光记',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        // 限制极端系统字体缩放，保护卡片高还原度排版
        final clamped = mq.textScaler.clamp(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.15,
        );
        return MediaQuery(
          data: mq.copyWith(textScaler: clamped),
          child: _SplashOverlayHost(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

/// 启动无缝衔接遮罩：数据就绪后柔和淡出到首页，避免冷启动黑屏或白屏闪烁
class _SplashOverlayHost extends ConsumerStatefulWidget {
  const _SplashOverlayHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_SplashOverlayHost> createState() => _SplashOverlayHostState();
}

class _SplashOverlayHostState extends ConsumerState<_SplashOverlayHost> {
  bool _minTimePassed = false;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 550), () {
      if (mounted) {
        setState(() => _minTimePassed = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entriesReady = !ref.watch(entriesProvider).isLoading;
    final showSplash = !(_minTimePassed && entriesReady);

    return Stack(
      children: [
        widget.child,
        if (!_removed)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !showSplash,
              child: AnimatedOpacity(
                opacity: showSplash ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                onEnd: () {
                  if (!showSplash && mounted) {
                    setState(() => _removed = true);
                  }
                },
                child: const ColoredBox(
                  color: AppColors.background,
                  child: Image(
                    image: AssetImage('assets/images/splash_poster.png'),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
