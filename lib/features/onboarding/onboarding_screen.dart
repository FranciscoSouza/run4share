import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/brand.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/onboarding/onboarding.dart';
import 'package:run4share/features/onboarding/onboarding_art.dart';
import 'package:run4share/features/pro/pro_store.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/logo.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';

const _pageCount = 5;

/// The five-page introduction (approved by Francisco, 10 Dec 2026): first
/// launch, or from Settings ([replay]).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({this.replay = false, super.key});

  /// Opened from Settings: finishing goes back there, not Home.
  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  var _page = 0;

  /// The store's price for "See what's in Pro"; null shows no price.
  late final Future<ProOffer?> _offer;

  @override
  void initState() {
    super.initState();
    _offer = ref.read(proStoreProvider).offer().catchError((Object _) => null);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finish({bool seePro = false}) async {
    final router = GoRouter.of(context);
    ref.track(
      seePro ? AnalyticsEvent.onboardingSeePro : AnalyticsEvent.onboardingDone,
      {'page': _page + 1, 'replay': widget.replay},
    );
    await ref.read(onboardingDoneProvider.notifier).complete();
    if (widget.replay) {
      router.pop();
    } else {
      router.go(AppRoutes.activities);
    }
    if (seePro) await router.push(AppRoutes.pro);
  }

  /// An open Duo: each page's picture fills the left half, its words are on
  /// the right between what stays.
  Widget _wide(
    BuildContext context,
    Widget header,
    Widget pages,
    Widget footer,
  ) {
    final inset = MediaQuery.paddingOf(context);
    final half = MediaQuery.sizeOf(context).width / 2;
    return Stack(
      children: [
        Positioned.fill(child: pages),
        Positioned(
          top: AppSpacing.lg,
          left: half,
          right: inset.right,
          child: header,
        ),
        Positioned(
          bottom: inset.bottom,
          left: half,
          right: inset.right,
          child: footer,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = _page == _pageCount - 1;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 12, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            const AppLogo(
              fontSize: 24,
              color: AppColors.neutral100,
            ),
            const Spacer(),
            if (last)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: ProBadge(),
              )
            else
              TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.neutral80,
                ),
                child: Text(
                  l10n.onboardingSkip,
                  style: AppText.button,
                ),
              ),
          ],
        ),
      ),
    );
    final pages = PageView(
      controller: _pages,
      onPageChanged: (page) {
        setState(() => _page = page);
        ref.track(AnalyticsEvent.onboardingPage, {
          'page': page + 1,
        });
      },
      children: [
        for (var i = 1; i <= _pageCount; i++)
          _Page(page: i, current: i == _page + 1),
      ],
    );
    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dots(page: _page),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary50,
                foregroundColor: AppColors.neutral100,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: AppText.button.copyWith(fontSize: 17),
              ),
              onPressed: last ? _finish : () => _goTo(_page + 1),
              child: Text(
                last ? l10n.onboardingStart : l10n.onboardingNext,
              ),
            ),
          ),
          if (last)
            FutureBuilder<ProOffer?>(
              future: _offer,
              builder: (context, snapshot) => TextButton(
                onPressed: () => _finish(seePro: true),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.neutral90,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  switch (snapshot.data) {
                    final offer? => l10n.onboardingSeeProPrice(offer.price),
                    null => l10n.onboardingSeePro,
                  },
                  style: AppText.button,
                ),
              ),
            ),
        ],
      ),
    );
    return Theme(
      data: AppTheme.dark,
      // No app bar here, so the status bar is set by hand: light icons on
      // the dark page (they were dark on dark on iPhone).
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: PopScope(
          canPop: _page == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _page > 0) _goTo(_page - 1);
          },
          child: Scaffold(
            backgroundColor: AppColors.neutral0,
            body: context.windowShape.isWide
                ? _wide(context, header, pages, footer)
                : SafeArea(
                    child: Column(
                      children: [
                        header,
                        Expanded(
                          child: pages,
                        ),
                        footer,
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Art on top (at most about half the height), then title and body.
/// The text scrolls rather than ever running under the bottom bar.
class _Page extends ConsumerWidget {
  const _Page({required this.page, required this.current});

  final int page;

  /// Only the page on show moves.
  final bool current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final health = switch (healthSourceFor(ref.watch(platformProvider))) {
      HealthSource.appleHealth => Brand.appleHealth,
      _ => Brand.healthConnect,
    };
    final (title, body) = switch (page) {
      1 => (l10n.onboardingTitle1, l10n.onboardingBody1),
      2 => (l10n.onboardingTitle2, l10n.onboardingBody2(health)),
      3 => (l10n.onboardingTitle3, l10n.onboardingBody3),
      4 => (l10n.onboardingTitle4, l10n.onboardingBody4),
      _ => (l10n.onboardingTitle5, l10n.onboardingBody5),
    };
    final size = MediaQuery.sizeOf(context);
    final shape = context.windowShape;
    if (shape.isWide) {
      final inset = MediaQuery.paddingOf(context);
      return Row(
        children: [
          SizedBox(
            width: size.width / 2,
            height: double.infinity,
            child: FillingArt(page: page, playing: current),
          ),
          Expanded(
            child: Padding(
              // Between the logo and the button, which stay.
              padding: EdgeInsets.fromLTRB(
                24,
                84,
                24 + inset.right,
                168 + inset.bottom,
              ),
              child: Center(
                child: SingleChildScrollView(
                  child: _Words(title: title, body: body, large: true),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 48;
        final height = (shape.isTall
                // Between the logo and the fold: the words start under it.
                ? size.height / 2 - MediaQuery.viewPaddingOf(context).top - 80
                : (constraints.maxHeight * 0.48)
                    .clamp(shape == WindowShape.closed ? 160.0 : 240.0, 420.0))
            .clamp(0.0, width / artSize.aspectRatio);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  height: height,
                  width: height * artSize.aspectRatio,
                  child: OnboardingArt(page: page, playing: current),
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: SingleChildScrollView(
                  child: _Words(title: title, body: body),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({required this.title, required this.body, this.large = false});

  final String title;
  final String body;
  final bool large;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppText.onboardingTitle.copyWith(
              color: AppColors.neutral100,
              fontSize: large ? 48 : null,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: AppText.onboardingBody.copyWith(color: AppColors.neutral70),
          ),
          const SizedBox(height: 8),
        ],
      );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.page});

  final int page;

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.l10n.onboardingPageOf(page + 1, _pageCount),
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _pageCount; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == page ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == page ? AppColors.primary50 : AppColors.neutral20,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      );
}
