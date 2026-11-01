import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/shoe.dart';
import '../../repositories/shoe_repository.dart';
import '../../models/workout.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/profile_repository.dart';
import '../planos_de_treino/details/workout_detail_screen.dart';
import '../dashboard/widgets/workout_calendar.dart';
import 'widgets/profile_header.dart';
import 'widgets/stats_bento.dart';
import 'widgets/achievements_gallery.dart';
import 'athlete_rank_tree_screen.dart';
import 'workout_history_screen.dart';
import '../settings/settings_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final ScrollController _scrollController = ScrollController();
  int _section = 0;

  Workout? _best1kWorkout;
  double _best1kPace = double.infinity;

  Workout? _best5kWorkout;
  double _best5kPace = double.infinity;

  Workout? _best10kWorkout;
  double _best10kPace = double.infinity;

  Workout? _longestRunWorkout;
  double _longestRunDistance = 0.0;

  @override
  void initState() {
    super.initState();
    _loadShoes();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadShoes() async {
    await ProfileRepository().load();
    await ShoeRepository().loadShoes();
    await WorkoutRepository().loadWorkouts();
    _calculateRecords();
    if (mounted) setState(() {});
  }

  Widget _buildAccountSyncSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ARMAZENAMENTO LOCAL',
          style: TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.phone_android, color: AppColors.primaryContainer),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Treinos, alimentação e histórico ficam salvos neste dispositivo. '
                  'O aplicativo funciona sem conta e sem sincronização com a nuvem.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddShoeDialog() {
    final brandController = TextEditingController();
    final modelController = TextEditingController();
    final limitController = TextEditingController(text: '800');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Cadastrar Novo Tênis',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: brandController,
              decoration: const InputDecoration(
                labelText: 'Marca',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: modelController,
              decoration: const InputDecoration(
                labelText: 'Modelo',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Vida Útil Estimada (km)',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () async {
              final brand = brandController.text.trim();
              final model = modelController.text.trim();
              final limit = double.tryParse(limitController.text) ?? 800.0;

              if (brand.isNotEmpty && model.isNotEmpty) {
                final shoe = Shoe(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  brand: brand,
                  name: model,
                  maxMileageKm: limit,
                  mileageKm: 0.0,
                );
                await ShoeRepository().addShoe(shoe);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  _loadShoes();
                }
              }
            },
            child: const Text(
              'ADICIONAR',
              style: TextStyle(color: AppColors.primaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShoesSection() {
    final shoes = ShoeRepository().shoes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'MEUS TÊNIS',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add, color: AppColors.primaryContainer),
              onPressed: _showAddShoeDialog,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (shoes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.2),
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.directions_run_outlined,
                  color: AppColors.outlineVariant,
                  size: 36,
                ),
                SizedBox(height: 12),
                Text(
                  'Nenhum tênis cadastrado',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Adicione seus tênis para monitorar a quilometragem e evitar lesões.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: shoes.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final shoe = shoes[index];
              final progress = (shoe.mileageKm / shoe.maxMileageKm).clamp(
                0.0,
                1.0,
              );
              final isCloseToLimit = progress >= 0.9;

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: shoe.isActive
                        ? AppColors.primaryContainer.withValues(alpha: 0.4)
                        : AppColors.outlineVariant.withValues(alpha: 0.15),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${shoe.brand} ${shoe.name}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${shoe.mileageKm.toStringAsFixed(1)} km rodados de ${shoe.maxMileageKm.toStringAsFixed(0)} km',
                                style: const TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Active Badge/Button
                        if (shoe.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primaryContainer,
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'ATIVO',
                              style: TextStyle(
                                color: AppColors.primaryContainer,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () async {
                              await ShoeRepository().setActiveShoe(shoe.id);
                              _loadShoes();
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'ATIVAR',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await ShoeRepository().removeShoe(shoe.id);
                            _loadShoes();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.outlineVariant.withValues(
                          alpha: 0.2,
                        ),
                        color: isCloseToLimit
                            ? Colors.orangeAccent
                            : AppColors.primaryContainer,
                      ),
                    ),
                    if (isCloseToLimit) ...[
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orangeAccent,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Atenção: Tênis próximo do limite recomendado de uso!',
                            style: TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  void _calculateRecords() {
    final workouts = WorkoutRepository().workouts;

    _best1kWorkout = null;
    _best1kPace = double.infinity;

    _best5kWorkout = null;
    _best5kPace = double.infinity;

    _best10kWorkout = null;
    _best10kPace = double.infinity;

    _longestRunWorkout = null;
    _longestRunDistance = 0.0;

    for (final w in workouts) {
      final double dist = w.distance ?? 0.0;

      // 1. Longest run
      if (dist > _longestRunDistance) {
        _longestRunDistance = dist;
        _longestRunWorkout = w;
      }

      // 2. Best 1K (from splits)
      for (int i = 0; i < w.splits.length; i++) {
        final double splitPace = w.splits[i];
        final double splitDist = (i == w.splits.length - 1) ? dist - i : 1.0;
        if (splitDist > 0.95 && splitPace > 10.0) {
          if (splitPace < _best1kPace) {
            _best1kPace = splitPace;
            _best1kWorkout = w;
          }
        }
      }

      // 3. Best 5K
      if (dist >= 5.0 && w.totalSeconds > 10) {
        final double avgPace = w.totalSeconds / dist;
        if (avgPace < _best5kPace) {
          _best5kPace = avgPace;
          _best5kWorkout = w;
        }
      }

      // 4. Best 10K
      if (dist >= 10.0 && w.totalSeconds > 10) {
        final double avgPace = w.totalSeconds / dist;
        if (avgPace < _best10kPace) {
          _best10kPace = avgPace;
          _best10kWorkout = w;
        }
      }
    }
  }

  String _formatPace(double paceDecimal) {
    if (paceDecimal.isInfinite || paceDecimal.isNaN || paceDecimal < 0.1) {
      return '--:--';
    }
    final minutes = paceDecimal ~/ 60;
    final seconds = (paceDecimal % 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatRecordDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    return '$day/$month/$year';
  }

  Widget _buildRecordsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'RECORDES PESSOAIS',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.emoji_events_outlined,
              color: AppColors.primaryContainer,
              size: 18,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 1K',
                value: _best1kWorkout != null
                    ? '${_formatPace(_best1kPace)} /km'
                    : '--:--',
                workout: _best1kWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 5K',
                value: _best5kWorkout != null
                    ? '${_formatPace(_best5kPace)} /km'
                    : '--:--',
                workout: _best5kWorkout,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 10K',
                value: _best10kWorkout != null
                    ? '${_formatPace(_best10kPace)} /km'
                    : '--:--',
                workout: _best10kWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRecordCard(
                title: 'Maior Corrida',
                value: _longestRunWorkout != null
                    ? '${_longestRunDistance.toStringAsFixed(2)} km'
                    : '0.00 km',
                workout: _longestRunWorkout,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecordCard({
    required String title,
    required String value,
    required Workout? workout,
  }) {
    final hasRecord = workout != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: hasRecord
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          WorkoutDetailScreen(workout: workout),
                    ),
                  );
                }
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    color: hasRecord
                        ? AppColors.primaryContainer
                        : AppColors.onSurfaceVariant,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasRecord ? _formatRecordDate(workout.date) : 'Sem registro',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRankTreeCard(BuildContext context) {
    final activeTitle =
        ProfileRepository().selectedTitle ??
        ProfileRepository().levelInfo.title;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryContainer.withValues(alpha: 0.15),
            AppColors.surfaceContainerHigh,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.of(context)
                .push(
                  MaterialPageRoute(
                    builder: (context) => const AthleteRankTreeScreen(),
                  ),
                )
                .then((_) {
                  if (mounted) {
                    setState(() {});
                  }
                });
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.hub_outlined,
                    color: AppColors.primaryContainer,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ÁRVORE DE RANKS',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'Anybody',
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Classe Ativa: ${activeTitle.toUpperCase()}',
                        style: const TextStyle(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Toque para visualizar e ramificar suas especializações.',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.onSurfaceVariant,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showResetProgressDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
            SizedBox(width: 8),
            Text(
              'Resetar Progresso?',
              style: TextStyle(
                color: AppColors.primary,
                fontFamily: 'Anybody',
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: const Text(
          'Isso apagará permanentemente todo o seu histórico de treinos, XP acumulado, nível e títulos conquistados na árvore de ranks. Esta ação não pode ser desfeita.\n\nDeseja continuar?',
          style: TextStyle(
            color: AppColors.onSurface,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              // 1. Clear workouts in repository
              await WorkoutRepository().clearAllWorkouts();

              // 2. Clear selected title in ProfileRepository
              await ProfileRepository().setSelectedTitle(null);

              // 3. Reload everything
              await _loadShoes();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text(
                      'Toda a sua progressão e histórico de treinos foram resetados.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'RESETAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionSelector() {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 0, label: Text('Resumo')),
        ButtonSegment(value: 1, label: Text('Atividades')),
        ButtonSegment(value: 2, label: Text('Tênis')),
      ],
      selected: {_section},
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: AppColors.surfaceContainer,
        foregroundColor: AppColors.onSurfaceVariant,
        selectedBackgroundColor: AppColors.primaryContainer,
        selectedForegroundColor: AppColors.onPrimaryFixed,
        side: BorderSide.none,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
      onSelectionChanged: (value) {
        setState(() => _section = value.first);
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      },
    );
  }

  Widget _buildHistorySection() {
    final workouts = WorkoutRepository().workouts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'HISTÓRICO DE ATIVIDADES',
                maxLines: 2,
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Ver histórico completo',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const WorkoutHistoryScreen(),
                  ),
                );
              },
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.list_alt_rounded,
                color: AppColors.primaryContainer,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        WorkoutCalendar(workouts: workouts),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Text(
          'PERFIL',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            color: AppColors.primary,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Configurações e Sincronização',
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              if (mounted) _loadShoes();
            },
          ),
          IconButton(
            tooltip: 'Histórico de atividades',
            icon: const Icon(Icons.history, color: AppColors.primary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const WorkoutHistoryScreen(),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            icon: const Icon(Icons.more_vert, color: AppColors.primary),
            onSelected: (value) async {
              if (value == 'settings') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                if (mounted) _loadShoes();
              } else if (value == 'reset') {
                _showResetProgressDialog(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Configurações'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'reset',
                child: Row(
                  children: [
                    Icon(Icons.restart_alt, size: 20, color: Colors.redAccent),
                    SizedBox(width: 12),
                    Text(
                      'Resetar progresso',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          const ProfileHeader(),
          const SizedBox(height: 20),
          _buildSectionSelector(),
          const SizedBox(height: 24),
          if (_section == 0) ...[
            const StatsBento(),
            const SizedBox(height: 20),
            _buildRankTreeCard(context),
            const SizedBox(height: 20),
            _buildRecordsSection(),
            const SizedBox(height: 20),
            const AchievementsGallery(),
          ] else if (_section == 1) ...[
            _buildHistorySection(),
          ] else ...[
            _buildShoesSection(),
            const SizedBox(height: 20),
            _buildAccountSyncSection(),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
