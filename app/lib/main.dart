import 'package:flutter/material.dart';
import 'package:tonychart/data/services/firebase_auth_service.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/features/app_shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseAuth = FirebaseAuthService();
  await firebaseAuth.initializeIfSupported();
  final viewModel = AppViewModel(firebaseAuthService: firebaseAuth);
  await viewModel.loadPersistedSession();
  runApp(TonyChartApp(viewModel: viewModel));
}

class TonyChartApp extends StatelessWidget {
  const TonyChartApp({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'tonychart',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: viewModel.themeMode,
          home: TonyChartAppShell(viewModel: viewModel),
        );
      },
    );
  }
}
