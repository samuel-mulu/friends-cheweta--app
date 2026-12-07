import 'package:flutter/material.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/features/wallet/presentation/widgets/balance_pill.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class GameHubScreen extends StatelessWidget {
  const GameHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.allGames), actions: const [BalancePill(), SizedBox(width: 12)]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: const [GameGrid()],
      ),
    );
  }
}
