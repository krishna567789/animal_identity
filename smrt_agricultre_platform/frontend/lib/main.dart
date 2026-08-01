import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/theme.dart';
import 'features/dashboard/presentation/navigation_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: SmartAgricultureApp(),
    ),
  );
}

class SmartAgricultureApp extends ConsumerWidget {
  const SmartAgricultureApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Smart Agriculture AI Platform',
      debugShowCheckedModeBanner: false,
      
      // Load curated HSL brand themes
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, 
      
      home: const NavigationShell(),
    );
  }
}
