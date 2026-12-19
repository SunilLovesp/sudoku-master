import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../domain/entities/game_state.dart';
import '../providers/game_provider.dart';
import '../widgets/common.dart';
import '../widgets/game_action_bar.dart';
import '../widgets/game_info_bar.dart';
import '../widgets/number_pad.dart';
import '../widgets/result_overlays.dart';
import '../widgets/sudoku_board.dart';
import 'settings_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameProvider _game;

  @override
  void initState() {
    super.initState();
    _game = context.read<GameProvider>();
    WidgetsBinding.instance.addObserver(this);
    _game.enterGame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game.leaveGame();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause the timer and save whenever the app leaves the foreground.
    if (state != AppLifecycleState.resumed) _game.pause();
  }

  Future<void> _confirmRestart() async {
    final ok = await showConfirmDialog(
      context,
      title: context.tr('restart_title'),
      message: context.tr('restart_message'),
      confirmLabel: context.tr('restart'),
      destructive: true,
    );
    if (ok) _game.restart();
  }

  void _openSettings() {
    _game.pause();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  void _goHome() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final state = game.game;

    if (game.isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [const CircularProgressIndicator(), const SizedBox(height: 16), Text(context.tr('generating'))],
          ),
        ),
      );
    }

    if (state == null || game.loadFailed) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 56, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                Text(context.tr('generation_failed'), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(onPressed: _goHome, child: Text(context.tr('back'))),
              ],
            ),
          ),
        ),
      );
    }

    final title = state.isDaily ? context.tr('daily_challenge') : context.tr(state.difficulty.labelKey);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: context.tr('restart'),
            onPressed: state.isPlaying ? _confirmRestart : null,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          IconButton(tooltip: context.tr('settings'), onPressed: _openSettings, icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, c) {
                final landscape = c.maxWidth > c.maxHeight * 1.15;
                return landscape ? _landscape() : _portrait();
              },
            ),
            if (state.status == GameStatus.won && game.lastWin != null)
              Positioned.fill(
                child: VictoryOverlay(
                  summary: game.lastWin!,
                  onNewGame: () => _game.startNewGame(game.lastWin!.difficulty),
                  onHome: _goHome,
                ),
              ),
            if (state.status == GameStatus.lost)
              Positioned.fill(
                child: GameOverOverlay(
                  mistakes: state.mistakes,
                  onRestart: _game.restart,
                  onNewGame: () => _game.startNewGame(state.difficulty),
                  onHome: _goHome,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Approximate height of the info bar, action bar and keypad (incl. gaps).
  static const double _portraitControlsHeight = 250;

  Widget _portrait() {
    return MaxWidth(
      maxWidth: 520,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: LayoutBuilder(
          builder: (context, c) {
            final boardSize = math.max(160.0, math.min(c.maxWidth, c.maxHeight - _portraitControlsHeight));
            return Column(
              children: [
                const GameInfoBar(),
                const SizedBox(height: 8),
                const Spacer(),
                SizedBox.square(dimension: boardSize, child: const SudokuBoard()),
                const Spacer(flex: 2),
                const GameActionBar(),
                const SizedBox(height: 14),
                const NumberPad(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _landscape() {
    return const Padding(
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(flex: 5, child: Center(child: SudokuBoard())),
          SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Column(
              children: [
                GameInfoBar(),
                SizedBox(height: 8),
                GameActionBar(),
                SizedBox(height: 8),
                Expanded(child: NumberPad(asGrid: true)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
