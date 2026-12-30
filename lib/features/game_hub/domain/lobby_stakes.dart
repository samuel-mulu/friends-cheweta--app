/// The stakes every game offers (whole ETB): the same fixed grid in the Ludo,
/// Dama and Karta lobbies. An amount with a catalog stake plays that stake;
/// any other is a custom stake (the server takes 5–10,000).
const lobbyStakesEtb = [50, 100, 200, 300, 400, 500, 700, 1000, 2000, 3000, 4000, 5000, 7000, 10000];

/// Where every lobby opens: the smallest amount.
final int firstLobbyStakeMinor = lobbyStakesEtb.first * 100;

bool isLobbyStake(int amountMinor) => amountMinor % 100 == 0 && lobbyStakesEtb.contains(amountMinor ~/ 100);
