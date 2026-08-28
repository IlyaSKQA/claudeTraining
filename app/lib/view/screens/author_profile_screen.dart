import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../controllers/author_profile_controller.dart';
import '../widgets/async_view.dart';

/// Экран 4: профиль автора с четырьмя показателями.
class AuthorProfileScreen extends StatefulWidget {
  const AuthorProfileScreen({super.key, required this.ownerId});

  final int ownerId;

  @override
  State<AuthorProfileScreen> createState() => _AuthorProfileScreenState();
}

class _AuthorProfileScreenState extends State<AuthorProfileScreen> {
  late final AuthorProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AuthorProfileController(GetAuthorProfile(AppScope.of(context)));
    _controller.load(widget.ownerId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль автора')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => AsyncView<AuthorProfile>(
          state: _controller.state,
          builder: (profile) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                profile.displayName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              _CountTile('Feature requests создано', profile.frCreated),
              _CountTile('Feature requests завершено', profile.frCompleted),
              _CountTile('Task cards создано', profile.taskCreated),
              _CountTile('Task cards завершено', profile.taskCompleted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(label),
          trailing: Text(
            '$value',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      );
}
