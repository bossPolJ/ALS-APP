import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/teacher_lesson_viewmodel.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import 'teacher_lesson_create_view.dart';

class TeacherLessonsView extends StatefulWidget {
  const TeacherLessonsView({super.key});

  @override
  State<TeacherLessonsView> createState() => _TeacherLessonsViewState();
}

class _TeacherLessonsViewState extends State<TeacherLessonsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthViewModel>();
      if (auth.currentUser != null) {
        context.read<TeacherLessonViewModel>().loadLessons(auth.currentUser!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Lessons')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TeacherLessonCreateView()),
          ).then((_) {
            final auth = context.read<AuthViewModel>();
            if (auth.currentUser != null) {
              context.read<TeacherLessonViewModel>().loadLessons(auth.currentUser!.id);
            }
          });
        },
        child: const Icon(Icons.add),
      ),
      body: Consumer<TeacherLessonViewModel>(
        builder: (context, vm, child) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (vm.lessons.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.book_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No lessons created yet',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('Tap + to create your first lesson',
                      style: TextStyle(color: Colors.grey[500])),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              final auth = context.read<AuthViewModel>();
              if (auth.currentUser != null) {
                await vm.loadLessons(auth.currentUser!.id);
              }
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vm.lessons.length,
              itemBuilder: (context, index) {
                final lesson = vm.lessons[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.book_outlined),
                    ),
                    title: Text(lesson.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${lesson.subject} • Grade ${lesson.gradeLevel}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (lesson.isPublished)
                          const Chip(
                            label: Text('Published',
                                style: TextStyle(fontSize: 11)),
                            padding: EdgeInsets.zero,
                          )
                        else
                          TextButton(
                            onPressed: () async {
                              await vm.publishLesson(lesson.id);
                            },
                            child: const Text('Publish'),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete Lesson'),
                                content: const Text(
                                    'Are you sure you want to delete this lesson?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(ctx, true),
                                    child: const Text('Delete',
                                        style:
                                            TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await vm.deleteLesson(lesson.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}