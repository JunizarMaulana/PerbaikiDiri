import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'repositories/link_repository.dart';
import 'viewmodels/app_state_viewmodel.dart';
import 'bloc/link_bloc.dart';
import 'routes/app_router.dart';
import 'widgets/app_theme.dart';
import 'services/notification_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await NotificationService().initNotifications();
  } catch (e) {
    debugPrint('Inisialisasi Firebase/Notifikasi gagal atau berjalan offline: $e');
  }
  runApp(const PerbaikiDiriApp());
}

class PerbaikiDiriApp extends StatelessWidget {
  const PerbaikiDiriApp({super.key});

  @override
  Widget build(BuildContext context) {
    final linkRepository = LinkRepository();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateViewModel()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => LinkBloc(linkRepository: linkRepository)),
        ],
        child: MaterialApp.router(
          title: 'PerbaikiDiri',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          routerConfig: AppRouter.router,
        ),
      ),
    );
  }
}
