import 'package:flutter/material.dart';
import 'package:flutter_gl/flutter_gl.dart';
import 'package:three_dart/three_dart.dart' as three;
import 'dart:math' as math;

void main() {
  runApp(const MaterialApp(home: SupermarketGame(), debugShowCheckedModeBanner: false));
}

class SupermarketGame extends StatefulWidget {
  const SupermarketGame({super.key});

  @override
  State<SupermarketGame> createState() => _SupermarketGameState();
}

class _SupermarketGameState extends State<SupermarketGame> {
  late FlutterGlPlugin gl;
  late three.Scene scene;
  late three.PerspectiveCamera camera;
  late three.WebGLRenderer renderer;
  late three.Object3D player;
  
  double moveX = 0.0;
  double moveY = 0.0;
  double lookX = 0.0;
  double lookY = 0.0;

  final double moveSpeed = 0.08;
  final double lookSpeed = 0.005;
  bool isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initGL();
  }

  Future<void> _initGL() async {
    gl = FlutterGlPlugin();
    await gl.initialize({'antialias': true, 'alpha': true, 'width': 800, 'height': 600});

    scene = three.Scene();
    scene.background = three.Color(0x87CEEB);

    camera = three.PerspectiveCamera(75, 1, 0.1, 1000);
    
    player = three.Object3D();
    player.position.set(0, 1.6, 5);
    player.add(camera);
    scene.add(player);

    scene.add(three.AmbientLight(0xffffff, 0.7));
    final dirLight = three.DirectionalLight(0xffffff, 0.8);
    dirLight.position.set(10, 20, 10);
    scene.add(dirLight);

    // زمین: MeshStandardMaterial حالا یه Map می‌گیره
    final floorGeo = three.PlaneGeometry(60, 60);
    final floorMat = three.MeshStandardMaterial({
      'color': 0x888888,
      'side': three.DoubleSide,
    });
    final floor = three.Mesh(floorGeo, floorMat);
    floor.rotation.x = -math.pi / 2;
    scene.add(floor);

    _createShelf(-3, -5, 0xff4444);
    _createShelf(0, -5, 0x4444ff);
    _createShelf(3, -5, 0x44ff44);

    // رندرر: حالا یه Map می‌گیره
    renderer = three.WebGLRenderer({
      'antialias': true,
      'alpha': true,
    });
    renderer.setSize(800, 600);

    setState(() { isInitialized = true; });
    _animate();
  }

  void _createShelf(double x, double z, int colorHex) {
    final geo = three.BoxGeometry(2, 3, 1);
    final mat = three.MeshStandardMaterial({
      'color': colorHex,
    });
    final shelf = three.Mesh(geo, mat);
    shelf.position.set(x, 1.5, z);
    scene.add(shelf);

    for (int i = -1; i <= 1; i++) {
      final itemGeo = three.BoxGeometry(0.3, 0.4, 0.3);
      final itemMat = three.MeshStandardMaterial({
        'color': 0xffff00,
      });
      final item = three.Mesh(itemGeo, itemMat);
      item.position.set(x + (i * 0.6), 3.2, z + 0.3);
      scene.add(item);
    }
  }

  void _animate() {
    Future.delayed(const Duration(milliseconds: 16), () {
      if (!mounted) return;

      final forward = three.Vector3(0, 0, -1);
      forward.applyQuaternion(player.quaternion);
      forward.multiplyScalar(moveY * moveSpeed);

      final right = three.Vector3(1, 0, 0);
      right.applyQuaternion(player.quaternion);
      right.multiplyScalar(moveX * moveSpeed);

      player.position.add(forward);
      player.position.add(right);

      player.rotation.y = -lookX;
      camera.rotation.x = (-lookY).clamp(-1.4, 1.4);

      renderer.render(scene, camera);
      _animate();
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      lookX -= details.delta.dx * lookSpeed;
      lookY -= details.delta.dy * lookSpeed;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onPanUpdate: _onPanUpdate,
              child: gl.browserCanvas ?? const SizedBox(),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 20,
            child: Row(
              children: [
                _buildMoveButton('▲', () => moveY = 1, () => moveY = 0),
                const SizedBox(width: 15),
                _buildMoveButton('▼', () => moveY = -1, () => moveY = 0),
                const SizedBox(width: 15),
                _buildMoveButton('◀', () => moveX = -1, () => moveX = 0),
                const SizedBox(width: 15),
                _buildMoveButton('▶', () => moveX = 1, () => moveX = 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoveButton(String icon, VoidCallback onPress, VoidCallback onRelease) {
    return GestureDetector(
      onTapDown: (_) => onPress(),
      onTapUp: (_) => onRelease(),
      onTapCancel: () => onRelease(),
      child: Container(
        width: 60, height: 60,
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.5), shape: BoxShape.circle),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
      ),
    );
  }

  @override
  void dispose() {
    gl.dispose();
    super.dispose();
  }
}
