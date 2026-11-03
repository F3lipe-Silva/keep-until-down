import 'dart:io';
import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../services/appwrite_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/gym_repository.dart';
import '../../../models/gym_workout.dart';
import 'exercise_detail_dialog.dart';
import 'exercise_media.dart';

class ExerciseLibraryView extends StatefulWidget {
  final bool selectMode;
  final List<GymExercise>? initialSelected;
  const ExerciseLibraryView({
    super.key,
    this.selectMode = false,
    this.initialSelected,
  });

  @override
  State<ExerciseLibraryView> createState() => _ExerciseLibraryViewState();
}

class _ExerciseLibraryViewState extends State<ExerciseLibraryView> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final List<GymExercise> _selectedExercises = [];
  final List<String> _muscleGroups = [
    'Todos',
    'Peito',
    'Costas',
    'Pernas',
    'Ombros',
    'Bíceps',
    'Tríceps',
    'Abdômen',
  ];
  String _selectedGroup = 'Todos';
  String _selectedType = 'Todos';

  /// Quando o teclado está aberto os filtros ficam recolhidos por padrão para
  /// liberar espaço para a lista. Este flag controla a expansão manual.
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialSelected != null) {
      _selectedExercises.addAll(widget.initialSelected!);
    }
    _searchController.addListener(() => setState(() {}));
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _toggleExerciseSelection(GymExercise exercise) {
    final index = _selectedExercises.indexWhere((e) => e.id == exercise.id);
    setState(() {
      if (index >= 0) {
        _selectedExercises.removeAt(index);
      } else {
        _selectedExercises.add(exercise);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<String?> _pickAndUploadExerciseImage(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.primaryContainer,
              ),
              title: const Text(
                'Tirar foto',
                style: TextStyle(color: AppColors.primary),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primaryContainer,
              ),
              title: const Text(
                'Escolher da galeria',
                style: TextStyle(color: AppColors.primary),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null) return null;

      final appDir = await getApplicationDocumentsDirectory();
      final ext = p.extension(picked.path).isEmpty
          ? '.jpg'
          : p.extension(picked.path);
      final filename = 'ex_${DateTime.now().millisecondsSinceEpoch}$ext';
      final savedFile = File('${appDir.path}/$filename');
      await File(picked.path).copy(savedFile.path);

      final auth = AuthService();
      if (auth.isAuthenticated && !auth.isOfflineSession) {
        try {
          final storage = Storage(AppwriteService.client);
          final fileId = 'ex_${DateTime.now().millisecondsSinceEpoch}';
          final res = await storage.createFile(
            bucketId: 'exercise_media',
            fileId: fileId,
            file: InputFile.fromPath(path: savedFile.path, filename: filename),
          );
          final fileUrl =
              '${AppwriteService.endpoint}/storage/buckets/exercise_media/files/${res.$id}/view?project=${AppwriteService.projectId}';
          return fileUrl;
        } catch (e) {
          debugPrint('Upload exercise media error: $e');
        }
      }
      return savedFile.path;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao escolher imagem: $e'),
            backgroundColor: Colors.orangeAccent,
          ),
        );
      }
      return null;
    }
  }

  void _showAddExerciseDialog() {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String type = 'gym';
    String group = 'Peito';
    String equipment = 'Nenhum';
    String difficulty = 'Iniciante';
    String? imageUrl;

    final equipmentOptions = [
      'Nenhum',
      'Peso Corporal',
      'Barra',
      'Halteres',
      'Polia',
      'Máquina',
      'Barra Fixa',
      'Barras Paralelas',
      'Banco',
      'Kettlebell',
      'Corda',
      'Elástico',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'NOVO EXERCÍCIO',
                      style: TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.onSurfaceVariant,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final picked = await _pickAndUploadExerciseImage(context);
                    if (picked != null) {
                      setDialogState(() => imageUrl = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: imageUrl != null
                        ? Row(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(14),
                                ),
                                child: SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: imageUrl!.startsWith('http')
                                      ? Image.network(
                                          imageUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : imageUrl!.startsWith('assets/')
                                      ? Image.asset(
                                          imageUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(imageUrl!),
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Imagem anexada',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setDialogState(() => imageUrl = null),
                              ),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: AppColors.primaryContainer,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Adicionar foto do exercício',
                                style: TextStyle(
                                  color: AppColors.primaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nome do Exercício',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TIPO',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['gym', 'calisthenics'].map((t) {
                    final isSelected = type == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(t == 'gym' ? 'Musculação' : 'Calistenia'),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => type = t),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'GRUPO MUSCULAR',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: group,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: _muscleGroups
                                .where((g) => g != 'Todos')
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => group = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EQUIPAMENTO',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: equipment,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: equipmentOptions
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => equipment = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'DIFICULDADE',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['Iniciante', 'Intermediário', 'Avançado'].map((d) {
                    final isSelected = difficulty == d;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(d),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => difficulty = d),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Descrição (opcional)',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurfaceVariant,
                          side: BorderSide(
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'CANCELAR',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isNotEmpty) {
                            final newExercise = GymExercise(
                              id: 'cust_${DateTime.now().millisecondsSinceEpoch}',
                              name: name,
                              muscleGroup: group,
                              type: type,
                              equipment: equipment,
                              difficulty: difficulty,
                              description: descriptionController.text.trim(),
                              imageUrl: imageUrl,
                              isCustom: true,
                            );
                            await GymRepository().addCustomExercise(
                              newExercise,
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              setState(() {});
                            }
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryFixed,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'CRIAR',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditExerciseDialog(GymExercise exercise) {
    final nameController = TextEditingController(text: exercise.name);
    final descriptionController = TextEditingController(
      text: exercise.description ?? '',
    );
    String type = exercise.type;
    String group = exercise.muscleGroup;
    String equipment = exercise.equipment;
    String difficulty = exercise.difficulty;
    String? imageUrl = exercise.imageUrl;

    final equipmentOptions = [
      'Nenhum',
      'Peso Corporal',
      'Barra',
      'Halteres',
      'Polia',
      'Máquina',
      'Barra Fixa',
      'Barras Paralelas',
      'Banco',
      'Kettlebell',
      'Corda',
      'Elástico',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'EDITAR EXERCÍCIO',
                      style: TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.onSurfaceVariant,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final picked = await _pickAndUploadExerciseImage(context);
                    if (picked != null) {
                      setDialogState(() => imageUrl = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: imageUrl != null
                        ? Row(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(14),
                                ),
                                child: SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: imageUrl!.startsWith('http')
                                      ? Image.network(
                                          imageUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : imageUrl!.startsWith('assets/')
                                      ? Image.asset(
                                          imageUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(imageUrl!),
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Imagem anexada',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setDialogState(() => imageUrl = null),
                              ),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: AppColors.primaryContainer,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Alterar foto do exercício',
                                style: TextStyle(
                                  color: AppColors.primaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nome do Exercício',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TIPO',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['gym', 'calisthenics'].map((t) {
                    final isSelected = type == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(t == 'gym' ? 'Musculação' : 'Calistenia'),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => type = t),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'GRUPO MUSCULAR',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: group,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: _muscleGroups
                                .where((g) => g != 'Todos')
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => group = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EQUIPAMENTO',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: equipment,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: equipmentOptions
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => equipment = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'DIFICULDADE',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['Iniciante', 'Intermediário', 'Avançado'].map((d) {
                    final isSelected = difficulty == d;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(d),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => difficulty = d),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Descrição (opcional)',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurfaceVariant,
                          side: BorderSide(
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'CANCELAR',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isNotEmpty) {
                            final updated = GymExercise(
                              id: exercise.id,
                              name: name,
                              muscleGroup: group,
                              type: type,
                              equipment: equipment,
                              difficulty: difficulty,
                              description: descriptionController.text.trim(),
                              imageUrl: imageUrl,
                              isCustom: true,
                            );
                            await GymRepository().updateCustomExercise(updated);
                            if (context.mounted) {
                              Navigator.pop(context);
                              setState(() {});
                            }
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryFixed,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'SALVAR',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteExercise(GymExercise exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Excluir Exercício',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja excluir "${exercise.name}" permanentemente?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'EXCLUIR',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await GymRepository().deleteCustomExercise(exercise.id);
      setState(() {});
    }
  }

  List<GymExercise> _getFilteredExercises() {
    final query = _searchController.text.toLowerCase().trim();
    List<GymExercise> list = GymRepository().getAllExercises();

    if (_selectedGroup != 'Todos') {
      list = list.where((e) => e.muscleGroup == _selectedGroup).toList();
    }

    if (_selectedType == 'Musculação') {
      list = list.where((e) => e.type == 'gym').toList();
    } else if (_selectedType == 'Calistenia') {
      list = list.where((e) => e.type == 'calisthenics').toList();
    }

    if (query.isNotEmpty) {
      list = list.where((e) => e.name.toLowerCase().contains(query)).toList();
    }

    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  String _activeFilterSummary() {
    final parts = <String>[];
    if (_selectedType != 'Todos') parts.add(_selectedType);
    if (_selectedGroup != 'Todos') parts.add(_selectedGroup);
    return parts.join(' · ');
  }

  Widget _buildCompactToggleChip({required bool expanded}) {
    final hasFilter = _activeFilterSummary().isNotEmpty;
    final highlighted = hasFilter || expanded;

    return InkWell(
      onTap: () => setState(() => _filtersExpanded = !expanded),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: highlighted
              ? AppColors.primaryContainer.withValues(alpha: 0.15)
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune,
              size: 15,
              color: highlighted
                  ? AppColors.primaryContainer
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              expanded ? 'OCULTAR' : 'FILTROS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                fontFamily: 'Anybody',
                color: highlighted
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        showCheckmark: false,
        label: Text(label),
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: selected
              ? AppColors.onPrimaryFixed
              : AppColors.onSurfaceVariant,
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        backgroundColor: AppColors.surfaceContainer,
        selectedColor: AppColors.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }

  /// Versão de uma única linha dos filtros, usada enquanto o teclado está
  /// aberto. Recolhida mostra só o resumo; expandida libera todos os chips na
  /// mesma linha.
  Widget _buildCompactFilterBar() {
    final summary = _activeFilterSummary();

    if (!_filtersExpanded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
        child: Row(
          children: [
            _buildCompactToggleChip(expanded: false),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                summary.isEmpty ? 'Nenhum filtro aplicado' : summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: summary.isEmpty
                      ? AppColors.onSurfaceVariant.withValues(alpha: 0.6)
                      : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
      child: Row(
        children: [
          _buildCompactToggleChip(expanded: true),
          const SizedBox(width: 10),
          for (final type in ['Todos', 'Musculação', 'Calistenia'])
            _buildCompactChip(
              label: type,
              selected: _selectedType == type,
              onTap: () => setState(() => _selectedType = type),
            ),
          Container(
            width: 1,
            height: 20,
            margin: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
            color: AppColors.outlineVariant.withValues(alpha: 0.4),
          ),
          for (final group in _muscleGroups)
            _buildCompactChip(
              label: group,
              selected: _selectedGroup == group,
              onTap: () => setState(() => _selectedGroup = group),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredExercises();

    final Map<String, List<GymExercise>> grouped = {};
    for (var ex in filtered) {
      grouped.putIfAbsent(ex.muscleGroup, () => []).add(ex);
    }

    // Com o teclado aberto, cabeçalho e filtros são compactados para que a
    // lista continue visível e utilizável.
    final keyboardOpen =
        _searchFocus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;
    final compactFilters = keyboardOpen && !_filtersExpanded;

    return Column(
      children: [
        // Search bar and add button
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: keyboardOpen ? 4 : 10,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  style: const TextStyle(color: AppColors.primary),
                  decoration: InputDecoration(
                    hintText: 'Buscar exercício...',
                    hintStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    isDense: keyboardOpen,
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.onSurfaceVariant,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: AppColors.onSurfaceVariant,
                            ),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: _showAddExerciseDialog,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add,
                    color: AppColors.onPrimaryFixed,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Filtros: recolhidos em uma linha compacta enquanto o teclado está
        // aberto; expansíveis pelo próprio usuário.
        if (compactFilters)
          _buildCompactFilterBar()
        else ...[
          // Exercise Type filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: keyboardOpen ? 2 : 4,
            ),
            child: Row(
              children: ['Todos', 'Musculação', 'Calistenia'].map((type) {
                final isSelected = _selectedType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Text(type),
                    labelStyle: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? AppColors.onPrimaryFixed
                          : AppColors.onSurfaceVariant,
                    ),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _selectedType = type;
                      });
                    },
                    backgroundColor: AppColors.surfaceContainer,
                    selectedColor: AppColors.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primaryContainer
                            : AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Muscle Group filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: keyboardOpen ? 2 : 6,
            ),
            child: Row(
              children: _muscleGroups.map((group) {
                final isSelected = _selectedGroup == group;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    showCheckmark: false,
                    label: Text(group),
                    labelStyle: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? AppColors.onPrimaryFixed
                          : AppColors.onSurfaceVariant,
                    ),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _selectedGroup = group;
                      });
                    },
                    backgroundColor: AppColors.surfaceContainer,
                    selectedColor: AppColors.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primaryContainer
                            : AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        SizedBox(height: keyboardOpen ? 4 : 12),

        // Exercises list
        Expanded(
          child: filtered.isEmpty
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off,
                      color: AppColors.outlineVariant,
                      size: 64,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Nenhum exercício encontrado',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Anybody',
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: keyboardOpen ? 4 : 8,
                  ),
                  itemCount: grouped.keys.length,
                  itemBuilder: (context, idx) {
                    final groupName = grouped.keys.elementAt(idx);
                    final groupExercises = grouped[groupName]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Text(
                                groupName.toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'Anybody',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryContainer,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Divider(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.2,
                                  ),
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...groupExercises.map((exercise) {
                          final selectIndex = _selectedExercises.indexWhere(
                            (e) => e.id == exercise.id,
                          );
                          final isSelected = selectIndex >= 0;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: isSelected
                                ? AppColors.primaryContainer.withValues(
                                    alpha: 0.12,
                                  )
                                : AppColors.surfaceContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primaryContainer
                                    : AppColors.outlineVariant.withValues(
                                        alpha: 0.15,
                                      ),
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              onTap: () async {
                                if (widget.selectMode) {
                                  _toggleExerciseSelection(exercise);
                                } else {
                                  final result = await showExerciseDetailSheet(
                                    context,
                                    exercise,
                                  );
                                  if (result == 'edit' && context.mounted) {
                                    _showEditExerciseDialog(exercise);
                                  } else if (result == 'delete' &&
                                      context.mounted) {
                                    await _confirmAndDeleteExercise(exercise);
                                  }
                                }
                              },
                              leading: ExerciseMedia(
                                exercise: exercise,
                                width: 72,
                                height: 58,
                                animate: false,
                                showBadge: false,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              title: Text(
                                exercise.name,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                exercise.type == 'calisthenics'
                                    ? 'Calistenia • ${exercise.equipment}'
                                    : 'Musculação • ${exercise.equipment}',
                                style: TextStyle(
                                  color: AppColors.onSurfaceVariant.withValues(
                                    alpha: 0.7,
                                  ),
                                  fontSize: 11,
                                ),
                              ),
                              trailing: widget.selectMode
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.info_outline,
                                            color: AppColors.primaryContainer,
                                            size: 20,
                                          ),
                                          tooltip: 'Detalhes do exercício',
                                          onPressed: () =>
                                              showExerciseDetailSheet(
                                                context,
                                                exercise,
                                              ),
                                        ),
                                        const SizedBox(width: 2),
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primaryContainer
                                                : AppColors.surfaceContainerLow,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected
                                                  ? AppColors.primaryContainer
                                                  : AppColors.outlineVariant
                                                        .withValues(alpha: 0.6),
                                              width: isSelected ? 2 : 1.5,
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: AppColors
                                                          .primaryContainer
                                                          .withValues(
                                                            alpha: 0.4,
                                                          ),
                                                      blurRadius: 6,
                                                      offset: const Offset(
                                                        0,
                                                        2,
                                                      ),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          alignment: Alignment.center,
                                          child: isSelected
                                              ? Text(
                                                  '${selectIndex + 1}',
                                                  style: const TextStyle(
                                                    color: AppColors
                                                        .onPrimaryFixed,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                    fontFamily: 'Anybody',
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.add,
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                  size: 18,
                                                ),
                                        ),
                                      ],
                                    )
                                  : const Icon(
                                      Icons.info_outline,
                                      color: AppColors.onSurfaceVariant,
                                      size: 20,
                                    ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
        ),
        if (widget.selectMode)
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: keyboardOpen ? 8 : 12,
              bottom: keyboardOpen
                  ? 8
                  : MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              border: Border(
                top: BorderSide(
                  color: AppColors.outlineVariant.withValues(alpha: 0.2),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  offset: const Offset(0, -4),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_selectedExercises.isNotEmpty && !keyboardOpen) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_selectedExercises.length}',
                              style: const TextStyle(
                                color: AppColors.onPrimaryFixed,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                fontFamily: 'Anybody',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'ORDEM DE SELEÇÃO',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              fontFamily: 'Anybody',
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedExercises.clear();
                          });
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            'Limpar',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedExercises.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final ex = _selectedExercises[index];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    color: AppColors.onPrimaryFixed,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Anybody',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 160,
                                ),
                                child: Text(
                                  ex.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => _toggleExerciseSelection(ex),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                ElevatedButton(
                  onPressed: _selectedExercises.isNotEmpty
                      ? () => Navigator.of(context).pop(_selectedExercises)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    disabledBackgroundColor: AppColors.surfaceContainer,
                    disabledForegroundColor: AppColors.onSurfaceVariant
                        .withValues(alpha: 0.4),
                    minimumSize: Size(double.infinity, keyboardOpen ? 46 : 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _selectedExercises.isEmpty
                            ? Icons.touch_app_outlined
                            : Icons.check_circle_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _selectedExercises.isEmpty
                              ? 'TOQUE NOS EXERCÍCIOS PARA SELECIONAR'
                              : 'CONFIRMAR (${_selectedExercises.length}) EXERCÍCIO${_selectedExercises.length > 1 ? 'S' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5,
                            fontFamily: 'Anybody',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
