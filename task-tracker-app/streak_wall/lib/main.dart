import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'app/app_theme.dart';
import 'core/graphql/graphql_service.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/auth_state.dart';
import 'features/navigation/main_nav_wrapper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // graphql_flutter uses Hive to persist the cache across sessions.
  await initHiveForFlutter();
  runApp(const ProviderScope(child: StreakWallApp()));
}

class StreakWallApp extends ConsumerWidget {
  const StreakWallApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // GraphQLProvider must wrap the entire tree so any Query/Mutation widget
    // can access the client. The ValueNotifier wrapper is what graphql_flutter
    // requires to react to client changes.
    final clientNotifier = ref.watch(graphqlClientNotifierProvider);

    return GraphQLProvider(
      client: clientNotifier,
      child: MaterialApp(
        title: 'StreakWall',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        darkTheme: appTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

// Listens to auth state and routes to the correct screen.
// This will be expanded in Module 4 (screens).
class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return switch (authState) {
      AuthInitial() || AuthLoading() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      AuthAuthenticated() => const MainNavWrapper(),
      AuthUnauthenticated(:final errorMessage) => _LoginPlaceholder(
          errorMessage: errorMessage,
        ),
    };
  }
}

// Temporary login form — will be replaced by the full Auth screen in Module 4.
class _LoginPlaceholder extends ConsumerStatefulWidget {
  final String? errorMessage;
  const _LoginPlaceholder({this.errorMessage});

  @override
  ConsumerState<_LoginPlaceholder> createState() => _LoginPlaceholderState();
}

class _LoginPlaceholderState extends ConsumerState<_LoginPlaceholder> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('StreakWall')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  widget.errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => ref.read(authProvider.notifier).login(
                          email: _emailCtrl.text.trim(),
                          password: _passCtrl.text,
                        ),
                    child: const Text('Login'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ref.read(authProvider.notifier).register(
                          email: _emailCtrl.text.trim(),
                          password: _passCtrl.text,
                        ),
                    child: const Text('Register'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
