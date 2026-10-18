import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/activity_modality.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/rank_repository.dart';

class AthleteRankTreeScreen extends StatefulWidget {
  const AthleteRankTreeScreen({super.key});

  @override
  State<AthleteRankTreeScreen> createState() => _AthleteRankTreeScreenState();
}

class _AthleteRankTreeScreenState extends State<AthleteRankTreeScreen> {
  final TransformationController _transformationController =
      TransformationController();
  final double _canvasSize = 2400.0;
  final double _centerOffset = 1200.0;
  final double _nodeSize = 56.0;

  late RankRepository _rankRepo;
  late List<RankNode> _nodes;
  late Map<String, RankNode> _nodeMap;
  late Map<ActivityModality, int> _modalityXPs;
  late String? _activeTitle;

  RankNode? _selectedNode;

  @override
  void initState() {
    super.initState();
    _rankRepo = RankRepository();
    _nodes = _rankRepo.getNodes();
    _nodeMap = {for (var n in _nodes) n.id: n};
    _selectedNode = _nodeMap['start'];
    _updateStateData();

    // Center on the 'start' node (1200, 1200)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        final size = MediaQuery.of(context).size;
        final x = -(_centerOffset - size.width / 2);
        final y =
            -(_centerOffset -
                (size.height - 240) / 2); // adjust for bottom sheet
        _transformationController.value = Matrix4.identity()
          ..setTranslationRaw(x, y, 0.0);
      }
    });
  }

  void _updateStateData() {
    setState(() {
      _modalityXPs = _rankRepo.getModalityXPs();
      _activeTitle = ProfileRepository().selectedTitle;
    });
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'start':
        return const Color(0xFFFFFFFF);
      case 'run':
        return const Color(0xFF00E5FF); // Cyan
      case 'walk':
        return const Color(0xFF00E676); // Lime Green
      case 'bike':
        return const Color(0xFFFF9100); // Orange
      case 'jumprope':
        return const Color(0xFFD500F9); // Magenta
      case 'plank':
        return const Color(0xFFFF1744); // Red
      case 'calis':
        return const Color(0xFF2979FF); // Blue
      case 'gym':
        return const Color(0xFFC3F400); // Neon Green
      case 'hybrid':
        return const Color(0xFFFFD600); // Gold
      default:
        return AppColors.primaryContainer;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'start':
        return Icons.radar;
      case 'run':
        return Icons.directions_run;
      case 'walk':
        return Icons.directions_walk;
      case 'bike':
        return Icons.directions_bike;
      case 'jumprope':
        return Icons.bolt;
      case 'plank':
        return Icons.hourglass_empty;
      case 'calis':
        return Icons.accessibility_new;
      case 'gym':
        return Icons.fitness_center;
      case 'hybrid':
        return Icons.workspace_premium;
      default:
        return Icons.star;
    }
  }

  String _getModalityName(ActivityModality modality) {
    switch (modality) {
      case ActivityModality.run:
        return 'Corrida';
      case ActivityModality.treadmill:
        return 'Esteira';
      case ActivityModality.walk:
        return 'Caminhada';
      case ActivityModality.stationaryBike:
        return 'Bicicleta';
      case ActivityModality.plank:
        return 'Prancha';
      case ActivityModality.jumpRope:
        return 'Pular Corda';
      case ActivityModality.pushUp:
        return 'Calistenia';
      case ActivityModality.gym:
        return 'Academia';
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTitleNormalized = _activeTitle?.trim().toLowerCase();
    final isSelectedUnlocked =
        _selectedNode != null && _rankRepo.isNodeUnlocked(_selectedNode!);
    final isSelectedActive =
        _selectedNode != null &&
        activeTitleNormalized == _selectedNode!.title.trim().toLowerCase();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CONSTELAÇÃO DE ATLETA',
              style: TextStyle(
                fontFamily: 'Anybody',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            Text(
              'Explore seus ranks e ramificações (Estilo PoE/Tekken)',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // Grid background and interactive viewer
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _transformationController,
              minScale: 0.3,
              maxScale: 2.0,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(500),
              child: SizedBox(
                width: _canvasSize,
                height: _canvasSize,
                child: Stack(
                  children: [
                    // Carbon fiber/starry background look
                    Positioned.fill(
                      child: Container(color: AppColors.background),
                    ),

                    // Custom Paint for connections and background tier rings
                    Positioned.fill(
                      child: CustomPaint(
                        painter: RankTreePainter(
                          nodes: _nodes,
                          nodeMap: _nodeMap,
                          rankRepo: _rankRepo,
                          centerOffset: _centerOffset,
                          categoryColorGetter: _getCategoryColor,
                        ),
                      ),
                    ),

                    // Floating Nodes
                    ..._nodes.map((node) {
                      final isUnlocked = _rankRepo.isNodeUnlocked(node);
                      final isCurrentSelected = _selectedNode?.id == node.id;
                      final isActive =
                          activeTitleNormalized ==
                          node.title.trim().toLowerCase();
                      final color = _getCategoryColor(node.category);

                      return Positioned(
                        left: _centerOffset + node.x - _nodeSize / 2,
                        top: _centerOffset + node.y - _nodeSize / 2,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedNode = node;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: _nodeSize,
                            height: _nodeSize,
                            decoration: BoxDecoration(
                              color: isUnlocked
                                  ? color.withValues(alpha: 0.15)
                                  : AppColors.surfaceContainerHigh,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isCurrentSelected
                                    ? AppColors.primary
                                    : (isActive
                                          ? AppColors.primaryContainer
                                          : (isUnlocked
                                                ? color
                                                : AppColors.onSurfaceVariant
                                                      .withValues(
                                                        alpha: 0.35,
                                                      ))),
                                width: isCurrentSelected
                                    ? 3.0
                                    : (isActive ? 2.5 : 2.0),
                              ),
                              boxShadow: [
                                if (isActive)
                                  BoxShadow(
                                    color: AppColors.primaryContainer
                                        .withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  )
                                else if (isCurrentSelected)
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  )
                                else if (isUnlocked)
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                  ),
                              ],
                            ),
                            child: Icon(
                              _getCategoryIcon(node.category),
                              color: isUnlocked
                                  ? color
                                  : AppColors.onSurfaceVariant.withValues(
                                      alpha: 0.7,
                                    ),
                              size: node.id == 'start' ? 28 : 22,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),

          // Bottom card showing details of selected node
          if (_selectedNode != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _getCategoryColor(
                      _selectedNode!.category,
                    ).withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Title & Status
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedNode!.title.toUpperCase(),
                                  style: const TextStyle(
                                    fontFamily: 'Anybody',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _selectedNode!.category == 'start'
                                      ? 'NÓ INICIAL'
                                      : _selectedNode!.category == 'hybrid'
                                      ? 'CLASSE HÍBRIDA'
                                      : 'ESPECIALIZAÇÃO: ${_selectedNode!.category.toUpperCase()}',
                                  style: TextStyle(
                                    color: _getCategoryColor(
                                      _selectedNode!.category,
                                    ),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelectedUnlocked
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.1,
                                    )
                                  : AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelectedUnlocked
                                    ? AppColors.primaryContainer.withValues(
                                        alpha: 0.4,
                                      )
                                    : AppColors.outlineVariant.withValues(
                                        alpha: 0.2,
                                      ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isSelectedUnlocked
                                      ? Icons.check_circle
                                      : Icons.lock,
                                  size: 14,
                                  color: isSelectedUnlocked
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isSelectedUnlocked
                                      ? 'DESBLOQUEADO'
                                      : 'BLOQUEADO',
                                  style: TextStyle(
                                    color: isSelectedUnlocked
                                        ? AppColors.primaryContainer
                                        : AppColors.onSurfaceVariant,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Description
                      Text(
                        _selectedNode!.description,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Requirements details
                      if (_selectedNode!.requirements.isNotEmpty) ...[
                        const Text(
                          'REQUISITOS DE DESBLOQUEIO:',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._selectedNode!.requirements.entries.map((entry) {
                          final currentXP = _modalityXPs[entry.key] ?? 0;
                          final reqXP = entry.value;
                          final progress = (currentXP / reqXP).clamp(0.0, 1.0);
                          final color = _getCategoryColor(
                            _selectedNode!.category,
                          );

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _getModalityName(entry.key),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '$currentXP / $reqXP XP',
                                      style: TextStyle(
                                        color: currentXP >= reqXP
                                            ? AppColors.primaryContainer
                                            : AppColors.onSurfaceVariant,
                                        fontSize: 11,
                                        fontFamily: 'JetBrains Mono',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor:
                                        AppColors.surfaceContainerHigh,
                                    color: currentXP >= reqXP
                                        ? AppColors.primaryContainer
                                        : color.withValues(alpha: 0.7),
                                    minHeight: 6,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 16),
                      ],

                      // Actions
                      if (isSelectedUnlocked && _selectedNode!.id != 'start')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isSelectedActive
                                ? null
                                : () async {
                                    await ProfileRepository().setSelectedTitle(
                                      _selectedNode!.title,
                                    );
                                    _updateStateData();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          backgroundColor:
                                              AppColors.primaryContainer,
                                          content: Text(
                                            'Título de perfil alterado para: ${_selectedNode!.title.toUpperCase()}',
                                            style: const TextStyle(
                                              color: AppColors.onPrimaryFixed,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isSelectedActive
                                  ? AppColors.surfaceContainerHigh
                                  : AppColors.primaryContainer,
                              foregroundColor: isSelectedActive
                                  ? AppColors.onSurfaceVariant
                                  : AppColors.onPrimaryFixed,
                              disabledBackgroundColor:
                                  AppColors.surfaceContainerHigh,
                              disabledForegroundColor: AppColors
                                  .primaryContainer
                                  .withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              isSelectedActive
                                  ? 'TÍTULO ATIVO NO PERFIL'
                                  : 'DEFINIR COMO TÍTULO ATIVO',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RankTreePainter extends CustomPainter {
  final List<RankNode> nodes;
  final Map<String, RankNode> nodeMap;
  final RankRepository rankRepo;
  final double centerOffset;
  final Color Function(String) categoryColorGetter;

  RankTreePainter({
    required this.nodes,
    required this.nodeMap,
    required this.rankRepo,
    required this.centerOffset,
    required this.categoryColorGetter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 0. Draw background grid lines (size is 2400x2400)
    final gridPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    const double gridSpacing = 50.0;
    for (double i = 0.0; i <= size.width; i += gridSpacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), gridPaint);
    }
    for (double i = 0.0; i <= size.height; i += gridSpacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), gridPaint);
    }

    // 1. Draw concentric background guide rings for Tiers (like a cosmic radar grid)
    final ringPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final ringPaintMajor = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double center = centerOffset;
    final List<double> tierDistances = [200.0, 400.0, 600.0, 800.0, 1000.0];

    for (var dist in tierDistances) {
      canvas.drawCircle(
        Offset(center, center),
        dist,
        dist % 400 == 0 ? ringPaintMajor : ringPaint,
      );
    }

    // Draw cardinal axes
    final axisPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center - 1100, center),
      Offset(center + 1100, center),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center, center - 1100),
      Offset(center, center + 1100),
      axisPaint,
    );

    // 2. Draw connections (lines between nodes)
    final Set<String> drawnConnections = {};

    for (var node in nodes) {
      final isNodeUnlocked = rankRepo.isNodeUnlocked(node);
      final fromX = node.x + center;
      final fromY = node.y + center;

      for (var connId in node.connections) {
        final connNode = nodeMap[connId];
        if (connNode == null) continue;

        // Ensure each connection is drawn only once
        final connectionKey = node.id.compareTo(connNode.id) < 0
            ? '${node.id}_${connNode.id}'
            : '${connNode.id}_${node.id}';

        if (drawnConnections.contains(connectionKey)) continue;
        drawnConnections.add(connectionKey);

        final isConnUnlocked = rankRepo.isNodeUnlocked(connNode);
        final toX = connNode.x + center;
        final toY = connNode.y + center;

        final bool pathUnlocked = isNodeUnlocked && isConnUnlocked;

        final linePaint = Paint()
          ..color = pathUnlocked
              ? AppColors.primaryContainer.withValues(alpha: 0.55)
              : AppColors.outlineVariant.withValues(alpha: 0.35)
          ..strokeWidth = pathUnlocked ? 2.5 : 1.5
          ..style = PaintingStyle.stroke;

        canvas.drawLine(Offset(fromX, fromY), Offset(toX, toY), linePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
