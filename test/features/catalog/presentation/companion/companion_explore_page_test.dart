import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/core/widgets/control_chrome.dart';
import 'package:mi_iptv/core/widgets/mi_button.dart';
import 'package:mi_iptv/core/widgets/ui_state.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_copy.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_item.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_page.dart';

void main() {
  Future<void> pump(WidgetTester tester, {CompanionExplorePage? page}) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: page ?? const CompanionExplorePage(),
      ),
    );
    await tester.pump();
  }

  testWidgets('DSN-052 showcase catalog has rails and no video player', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text(CompanionExploreCopy.title), findsOneWidget);
    expect(find.text(CompanionExploreCopy.featuredTitle), findsOneWidget);
    expect(find.text(CompanionExploreCopy.liveTitle), findsOneWidget);
    expect(find.text(CompanionExploreCopy.moviesTitle), findsOneWidget);
    expect(find.text('Signal Night'), findsOneWidget);
    expect(find.text(CompanionExploreCopy.noPlayerNote), findsNothing);
    expect(find.byIcon(Icons.play_circle_outline), findsNothing);
    expect(find.byIcon(Icons.videocam), findsNothing);
  });

  testWidgets('send-to-TV emphasis resolves to companionLive', (tester) async {
    late Color fill;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: Builder(
          builder: (context) {
            fill = ControlChrome.resolve(
              context,
              state: UiState.defaults,
              role: ControlRole.button,
              emphasis: ControlEmphasis.sendToTv,
            ).fill;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(fill, AppColors.companionLive);
  });

  testWidgets('selecting a title shows Ember Reproducir en TV', (tester) async {
    CompanionExploreItem? sent;
    await pump(
      tester,
      page: CompanionExplorePage(
        onSendToTv: (item) async {
          sent = item;
          return '${CompanionExploreCopy.sentPrefix} ${item.title}';
        },
      ),
    );

    await tester.tap(find.byKey(const ValueKey('explore-featured-1')));
    await tester.pumpAndSettle();

    expect(find.text(CompanionExploreCopy.detailTitle), findsOneWidget);
    expect(find.text(CompanionExploreCopy.noPlayerNote), findsOneWidget);
    expect(find.text(CompanionExploreCopy.demoTvName), findsOneWidget);
    expect(find.text(CompanionExploreCopy.sendToTvLabel), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline), findsNothing);
    expect(find.byKey(const ValueKey('explore-detail-send-to-tv')), findsOneWidget);

    final button = tester.widget<MiButton>(
      find.widgetWithText(MiButton, CompanionExploreCopy.sendToTvLabel),
    );
    expect(button.emphasis, ControlEmphasis.sendToTv);

    await tester.tap(find.text(CompanionExploreCopy.sendToTvLabel));
    await tester.pump();

    expect(sent?.id, 'featured-1');
    expect(
      find.text('${CompanionExploreCopy.sentPrefix} Signal Night'),
      findsOneWidget,
    );
  });

  testWidgets('CMP-042 detail shows metadata, synopsis, and favorite toggle', (
    tester,
  ) async {
    CompanionExploreItem? favorited;
    await pump(
      tester,
      page: CompanionExplorePage(onFavoriteChanged: (item) => favorited = item),
    );

    await tester.tap(find.byKey(const ValueKey('explore-movie-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explore-detail-metadata')), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    expect(find.text('PG-13'), findsOneWidget);
    expect(find.text('1h 48m'), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-detail-synopsis')), findsOneWidget);
    expect(find.textContaining('coastal detective'), findsOneWidget);
    expect(find.text(CompanionExploreCopy.favoriteLabel), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline), findsNothing);
    expect(find.byIcon(Icons.videocam), findsNothing);

    await tester.tap(find.byKey(const ValueKey('explore-detail-favorite')));
    await tester.pump();

    expect(favorited?.id, 'movie-1');
    expect(favorited?.isFavorite, isTrue);
    expect(find.text(CompanionExploreCopy.favoritedLabel), findsOneWidget);
    expect(find.text(CompanionExploreCopy.favoriteLabel), findsNothing);
  });

  testWidgets('back returns to showcase rails', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('explore-movie-1')));
    await tester.pumpAndSettle();
    expect(find.text(CompanionExploreCopy.sendToTvLabel), findsOneWidget);

    await tester.tap(find.text(CompanionExploreCopy.backToCatalogLabel));
    await tester.pumpAndSettle();

    expect(find.text(CompanionExploreCopy.featuredTitle), findsOneWidget);
    expect(find.text(CompanionExploreCopy.sendToTvLabel), findsNothing);
  });
}
