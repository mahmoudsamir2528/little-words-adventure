/// Progress for one mini-game.
class GameProgress {
  const GameProgress({
    required this.gameId,
    this.stars = 0,
    this.completedActivities = 0,
  });

  final String gameId;
  final int stars;
  final int completedActivities;

  GameProgress copyWith({int? stars, int? completedActivities}) {
    return GameProgress(
      gameId: gameId,
      stars: stars ?? this.stars,
      completedActivities: completedActivities ?? this.completedActivities,
    );
  }
}
