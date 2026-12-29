import '../models/card_model.dart';
import '../models/tower_model.dart';
import '../models/tower_skin.dart';

class ArenaConstants {
  ArenaConstants._();

  static const double width = 18.0;
  static const double height = 24.0;
  static const int cols = 18;
  static const int rows = 24;

  static (double, double) snapToTile(double x, double y) {
    final col = x.floor().clamp(0, cols - 1);
    final row = y.floor().clamp(0, rows - 1);
    return (col + 0.5, row + 0.5);
  }

  static const double riverTop = 11.2;
  static const double riverBottom = 12.8;
  static const double riverCenterY = 12.0;

  static const double leftLaneX = 3.5;
  static const double rightLaneX = 14.5;
  static const double bridgeHalfWidth = 1.45;
  static const List<double> bridgeXs = [leftLaneX, rightLaneX];

  static const double regularDuration = 180.0;
  static const double doubleElixirThreshold = 60.0;
  static const double overtimeDuration = 60.0;
  static const double tiebreakerDrainPerSec = 145.0;

  static const double maxElixir = 10.0;
  static const double startingElixir = 0.0;
  static const double regularElixirPerSec = 1.0 / 2.8;
  static const double doubleElixirPerSec = 1.0 / 1.4;
  static const double twoVsTwoElixirScale = 0.85;
  static const double twoVsTwoTowerHpMultiplier = 1.45;

  static const double princessHp = 1600.0;
  static const double princessDamage = 68.0;
  static const double princessInterval = 0.85;
  static const double princessY = 4.25;
  // Lùi 0.5 ô từ mép cầu vào sân nhà để địch bước hẳn vào sân mới bắn (10.7 - 4.25 = 6.45)
  static const double princessBridgeInset = 0.5;
  static const double princessRange =
      (riverTop - princessBridgeInset) - princessY;
  static const double princessRadius = 1.19;

  static const double kingHp = 2600.0;
  static const double kingDamage = 88.0;
  static const double kingInterval = 1.00;
  static const double kingRange = 6.6;
  static const double kingRadius = 1.46;

  static const double playerExtendedMinY = 8.2;
  static const double aiExtendedMaxY = 15.8;

  static List<TowerModel> createInitialTowers({
    double hpMultiplier = 1.0,
    double aiHpMultiplier = 1.0,
    double aiDamageMultiplier = 1.0,
    QueenTowerMode playerQueenMode = QueenTowerMode.classic,
    QueenTowerMode opponentQueenMode = QueenTowerMode.classic,
  }) {
    final pHp = princessHp * hpMultiplier;
    final kHp = kingHp * hpMultiplier;
    final ePHp = princessHp * hpMultiplier * aiHpMultiplier;
    final eKHp = kingHp * hpMultiplier * aiHpMultiplier;
    final ePDamage = opponentQueenMode.damage * aiDamageMultiplier;
    final eKDamage = kingDamage * aiDamageMultiplier;
    return [
      TowerModel(
        id: 'ai_king',
        team: Team.ai,
        type: TowerType.king,
        lane: 1,
        x: width / 2,
        y: 2.35,
        radius: kingRadius,
        maxHp: eKHp,
        damage: eKDamage,
        attackInterval: kingInterval,
        range: kingRange,
        isActive: false,
      ),
      TowerModel(
        id: 'ai_left',
        team: Team.ai,
        type: TowerType.princess,
        lane: 0,
        x: leftLaneX,
        y: princessY,
        radius: princessRadius,
        maxHp: ePHp,
        damage: ePDamage,
        attackInterval: opponentQueenMode.attackInterval,
        range: princessRange,
        isActive: true,
        queenMode: opponentQueenMode,
      ),
      TowerModel(
        id: 'ai_right',
        team: Team.ai,
        type: TowerType.princess,
        lane: 2,
        x: rightLaneX,
        y: princessY,
        radius: princessRadius,
        maxHp: ePHp,
        damage: ePDamage,
        attackInterval: opponentQueenMode.attackInterval,
        range: princessRange,
        isActive: true,
        queenMode: opponentQueenMode,
      ),
      TowerModel(
        id: 'p_left',
        team: Team.player,
        type: TowerType.princess,
        lane: 0,
        x: leftLaneX,
        y: height - princessY,
        radius: princessRadius,
        maxHp: pHp,
        damage: playerQueenMode.damage,
        attackInterval: playerQueenMode.attackInterval,
        range: princessRange,
        isActive: true,
        queenMode: playerQueenMode,
      ),
      TowerModel(
        id: 'p_right',
        team: Team.player,
        type: TowerType.princess,
        lane: 2,
        x: rightLaneX,
        y: height - princessY,
        radius: princessRadius,
        maxHp: pHp,
        damage: playerQueenMode.damage,
        attackInterval: playerQueenMode.attackInterval,
        range: princessRange,
        isActive: true,
        queenMode: playerQueenMode,
      ),
      TowerModel(
        id: 'p_king',
        team: Team.player,
        type: TowerType.king,
        lane: 1,
        x: width / 2,
        y: height - 2.35,
        radius: kingRadius,
        maxHp: kHp,
        damage: kingDamage,
        attackInterval: kingInterval,
        range: kingRange,
        isActive: false,
      ),
    ];
  }

  static bool isOnBridgeX(double x) {
    for (final bx in bridgeXs) {
      if ((x - bx).abs() <= bridgeHalfWidth - 0.15) {
        return true;
      }
    }
    return false;
  }

  static double nearestBridgeX(double x) {
    return (x - leftLaneX).abs() <= (x - rightLaneX).abs()
        ? leftLaneX
        : rightLaneX;
  }

  static int laneOfX(double x) => x < width / 2 ? 0 : 2;
}
