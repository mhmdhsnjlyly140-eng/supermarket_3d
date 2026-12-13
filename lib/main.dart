import 'package:flutter/material.dart';
import 'package:three_js/three_js.dart' as three;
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
  three.Scene? scene;
  three.PerspectiveCamera? camera;
  three.WebGLRenderer? renderer;
  three.Object3D? player;

  double moveX = 0.0;
  double moveY = 0.0;
  double lookX = 0.0;
  double lookY = 0.0;

  final double moveSpeed = 0.08;
  final double lookSpeed = 0.005;
  bool isInitialized = false;
  bool isDisposed = false;

  @override
  void initState() {
    super.initState();
    _initGL();
  }

  Future<void> _initGL() async {
    // ۱. صحنه
    scene = three.Scene();
    scene!.background = three.Color.fromHex32(0x87CEEB);

    // ۲. دوربین (دید اول شخص)
    camera = three.PerspectiveCamera(75, 1, 0.1, 1000);

    // ۳. بازیکن
    player = three.Object3D();
    player!.position.setValues(0, 1.6, 5);
    player!.add(camera!);
    scene!.add(player!);

    // ۴. نورپردازی
    scene!.add(three.AmbientLight(0xffffff, 0.7));
    final dirLight = three.DirectionalLight(0xffffff, 0.8);
    dirLight.position.setValues(10, 20, 10);
    scene!.add(dirLight);

    // ۵. زمین
    final floorGeo = three.PlaneGeometry(60, 60);
    final floorMat = three.MeshStandardMaterial(three.MeshStandardMaterialOptions(
      color: 0x888888,
      side: three.DoubleSide,
    ));
    final floor = three.Mesh(floorGeo, floorMat);
    floor.rotation.x = -math.pi / 2;
    scene!.add(floor);

    // ۶. قفسه‌ها
    _createShelf(-3, -5, 0xff4444);
    _createShelf(0, -5, 0x4444ff);
    _createShelf(3, -5, 0x44ff44);

    // ۷. رندرر (نسخه جدید نیاز به پارامتر داره)
    renderer = three.WebGLRenderer(three.WebGLRendererParameters(
      antialias: true,
      alpha: true,
    ));
    renderer!.setSize(800, 600);
    renderer!.setAnimationLoop(_animate);

    if (mounted) {
      setState(() => isInitialized = true);
    }
  }

  void _createShelf(double x, double z, int colorHex) {
    final geo = three.BoxGeometry(2, 3, 1);
    final mat = three.MeshStandardMaterial(three.MeshStandardMaterialOptions(
      color: colorHex,
    ));
    final shelf = three.Mesh(geo, mat);
    shelf.position.setValues(x, 1.5, z);
    scene!.add(shelf);

    for (int i = -1; i <= 1; i++) {
      final itemGeo = three.BoxGeometry(0.3, 0.4, 0.3);
      final itemMat = three.MeshStandardMaterial(three.MeshStandardMaterialOptions(
        color: 0xffff00,
      ));
      final item = three.Mesh(itemGeo, itemMat);
      item.position.setValues(x + (i * 0.6), 3.2, z + 0.3);
      scene!.add(item);
    }
  }

  void _animate() {
    if (isDisposed) return;

    final forward = three.Vector3(0, 0, -1);
    forward.applyQuaternion(player!.quaternion);
    // multiplyScalar حذف شده → جایگزین: multiply
    forward.multiply(three.Vector3(moveY * moveSpeed, moveY * moveSpeed, moveY * moveSpeed));
    // روش صحیح‌تر و امن‌تر:
    final forwardScaled = three.Vector3(0, 0, moveY * moveSpeed);
    forwardScaled.applyQuaternion(player!.quaternion);

    final rightScaled = three.Vector3(moveX * moveSpeed, 0, 0);
    rightScaled.applyQuaternion(player!.quaternion);

    player!.position.add(forwardScaled);
    player!.position.add(rightScaled);

    player!.rotation.y = -lookX;
    camera!.rotation.x = (-lookY).clamp(-1.4, 1.4);

    renderer!.render(scene!, camera!);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      lookX -= details.delta.dx * lookSpeed;
      lookY -= details.delta.dy * lookSpeed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          if (isInitialized && renderer != null)
            Positioned.fill(
              child: GestureDetector(
                onPanUpdate: _onPanUpdate,
                // در three_js نسخه جدید، خروجی رندرر یه ویجت مستقیم هست
                child: renderer!.gl,
              ),
            )
          else
            const Center(child: CircularProgressIndicator()),

          if (isInitialized)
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
    isDisposed = true;
    renderer?.dispose();
    super.dispose();
  }
}
