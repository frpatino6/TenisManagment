import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/widgets/glass_list.dart';
import '../providers/students_provider.dart';
import '../widgets/student_card.dart';

class StudentsListScreen extends ConsumerStatefulWidget {
  const StudentsListScreen({super.key});

  @override
  ConsumerState<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends ConsumerState<StudentsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(studentsListProvider);
    final filteredStudents = ref.watch(filteredStudentsProvider(_searchQuery));

    return FrostedScaffold(
      title: const Text('Mis Estudiantes'),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.invalidate(studentsListProvider);
          },
        ),
      ],
      body: Builder(
        builder: (context) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar estudiantes...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  _debounceTimer?.cancel();
                  _debounceTimer = Timer(Timeouts.debounceSearch, () {
                    setState(() {
                      _searchQuery = value;
                    });
                  });
                },
              ),
            ),

            Expanded(
              child: studentsAsync.when(
                data: (students) {
                  if (filteredStudents.isEmpty) {
                    return _buildEmptyState(context, _searchQuery.isNotEmpty);
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(studentsListProvider);
                    },
                    child: CustomScrollView(
                      scrollCacheExtent: const ScrollCacheExtent.pixels(500),
                      slivers: [
                        GlassSliverList(
                          title: 'Estudiantes',
                          detail: filteredStudents.length == 1
                              ? '1 estudiante'
                              : '${filteredStudents.length} estudiantes',
                          itemCount: filteredStudents.length,
                          itemBuilder: (context, index) {
                            final student = filteredStudents[index];
                            return StudentCard(
                              key: ValueKey('student_${student.id}_$index'),
                              student: student,
                              onTap: () {
                                context.push('/student-profile/${student.id}');
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
                loading: () => _buildLoadingState(context),
                error: (error, stackTrace) => _buildErrorState(context, error),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: FrostedSurface(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: theme.colorScheme.primary),
            const Gap(16),
            Text('Cargando estudiantes...', style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        child: FrostedSurface(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const Gap(16),
              Text(
                'Error al cargar estudiantes',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const Gap(8),
              Text(
                error.toString(),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const Gap(24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.invalidate(studentsListProvider);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isSearching) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        child: FrostedSurface(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSearching ? Icons.search_off : Icons.people_outline,
                size: 64,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const Gap(16),
              Text(
                isSearching
                    ? 'No se encontraron estudiantes'
                    : 'No tienes estudiantes aún',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const Gap(8),
              Text(
                isSearching
                    ? 'Intenta con otros términos de búsqueda'
                    : 'Los estudiantes aparecerán aquí cuando reserven clases contigo',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (!isSearching) ...[
                const Gap(24),
                ElevatedButton.icon(
                  onPressed: () {
                    context.go('/professor-home');
                  },
                  icon: const Icon(Icons.schedule),
                  label: const Text('Publicar Horario'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
