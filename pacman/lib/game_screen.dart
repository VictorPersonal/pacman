import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'constants.dart';
import 'game_map.dart';
import 'game_painter.dart';
import 'score_display.dart';
import 'win_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  double pacmanX = 1.0;
  double pacmanY = 1.0;
  int score = 0;
  String direction = 'right';
  late Timer gameTimer;
  bool gameRunning = true;

  // Para detección de swipe
  Offset? _swipeStart;
  static const double _swipeThreshold = 20.0;

  @override
  void initState() {
    super.initState();
    GameMap.resetMap();
    startGame();
  }

  void startGame() {
    gameTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (timer) {
        if (gameRunning) {
          movePacman();
        }
      },
    );
  }

  @override
  void dispose() {
    gameTimer.cancel();
    super.dispose();
  }

  void resetGame() {
    setState(() {
      pacmanX = 1.0;
      pacmanY = 1.0;
      score = 0;
      direction = 'right';
      gameRunning = true;
      GameMap.resetMap();
    });
  }

  void movePacman() {
    setState(() {
      double newX = pacmanX;
      double newY = pacmanY;

      switch (direction) {
        case 'right':
          newX += 0.5;
          break;
        case 'left':
          newX -= 0.5;
          break;
        case 'up':
          newY -= 0.5;
          break;
        case 'down':
          newY += 0.5;
          break;
      }

      int gridX = newX.round();
      int gridY = newY.round();

      if (!GameMap.isWall(gridX, gridY)) {
        pacmanX = newX;
        pacmanY = newY;

        final cell = GameMap.layout[gridY][gridX];
        if (cell == 2) {
          GameMap.layout[gridY][gridX] = 0;
          score += kNormalDotPoints;
        } else if (cell == 3) {
          GameMap.layout[gridY][gridX] = 0;
          score += kPowerDotPoints;
        }

        bool allDotsEaten = true;
        for (int y = 0; y < kMapHeight; y++) {
          for (int x = 0; x < kMapWidth; x++) {
            if (GameMap.layout[y][x] == 2 || GameMap.layout[y][x] == 3) {
              allDotsEaten = false;
              break;
            }
          }
          if (!allDotsEaten) break;
        }

        if (allDotsEaten) {
          gameRunning = false;
          showWinDialog(context, score, resetGame);
        }
      }
    });
  }

  void changeDirection(String newDirection) {
    if (gameRunning) {
      setState(() {
        direction = newDirection;
      });
    }
  }

  void _handleSwipeStart(DragStartDetails details) {
    _swipeStart = details.globalPosition;
  }

  void _handleSwipeEnd(DragEndDetails details) {
    // handled in update
  }

  void _handleSwipeUpdate(DragUpdateDetails details) {
    if (_swipeStart == null) return;
    final delta = details.globalPosition - _swipeStart!;

    if (delta.distance < _swipeThreshold) return;

    if (delta.dx.abs() > delta.dy.abs()) {
      changeDirection(delta.dx > 0 ? 'right' : 'left');
    } else {
      changeDirection(delta.dy > 0 ? 'down' : 'up');
    }

    _swipeStart = details.globalPosition; // reset para swipes continuos
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      autofocus: true,
      focusNode: FocusNode()..requestFocus(),
      onKey: (RawKeyEvent event) {
        if (event is RawKeyDownEvent && gameRunning) {
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            changeDirection('right');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            changeDirection('left');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            changeDirection('up');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            changeDirection('down');
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            ScoreDisplay(score: score, onReset: resetGame),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onPanStart: _handleSwipeStart,
                  onPanUpdate: _handleSwipeUpdate,
                  onPanEnd: _handleSwipeEnd,
                  child: Container(
                    width: 450,
                    height: 300,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, width: 3),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: CustomPaint(
                      painter: GamePainter(
                        pacmanX: pacmanX,
                        pacmanY: pacmanY,
                        direction: direction,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Controles táctiles tipo D-Pad
            _buildDPad(),
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                gameRunning ? '🎮 Jugando...' : '⏸️ Juego pausado',
                style: TextStyle(
                  color: gameRunning ? Colors.green : Colors.orange,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDPad() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: SizedBox(
        width: 160,
        height: 160,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Arriba
            Positioned(
              top: 0,
              left: 50,
              child: _DPadButton(
                icon: Icons.arrow_upward,
                onPressed: () => changeDirection('up'),
              ),
            ),
            // Abajo
            Positioned(
              bottom: 0,
              left: 50,
              child: _DPadButton(
                icon: Icons.arrow_downward,
                onPressed: () => changeDirection('down'),
              ),
            ),
            // Izquierda
            Positioned(
              left: 0,
              top: 50,
              child: _DPadButton(
                icon: Icons.arrow_back,
                onPressed: () => changeDirection('left'),
              ),
            ),
            // Derecha
            Positioned(
              right: 0,
              top: 50,
              child: _DPadButton(
                icon: Icons.arrow_forward,
                onPressed: () => changeDirection('right'),
              ),
            ),
            // Centro decorativo
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.blue[800],
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DPadButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _DPadButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      onTapDown: (_) => onPressed(), // respuesta inmediata al tocar
      child: Container(
        width: 55,
        height: 55,
        decoration: BoxDecoration(
          color: Colors.blue[900],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.yellow, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.yellow.withAlpha(60),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.yellow, size: 28),
      ),
    );
  }
}