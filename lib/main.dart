import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/screens/login_screen.dart';
import 'features/home/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ufdwufmsghhrwyqlutsk.supabase.co',
    anonKey: 'sb_publishable_K0tTl1u38EqDK7E7jcTavQ_FluqagiB', 
  );

  runApp(const CreatixApp());
}

class CreatixApp extends StatelessWidget {
  const CreatixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CREATIX',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6200EE),
        brightness: Brightness.light,
      ),
      // Menggunakan StreamBuilder agar aplikasi "mendengarkan" status login secara real-time
      home: StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          // Loading state saat mengecek koneksi
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final session = snapshot.data?.session;

          if (session != null) {
            return const HomeScreen(); // Jika sudah login, ke Home
          } else {
            return const LoginScreen(); // Jika belum/logout, ke Login
          }
        },
      ),
    );
  }
}