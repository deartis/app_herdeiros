import 'widgets/update_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'features/home/home_screen.dart';
import 'services/api_service.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Controle de Herança',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 2),
    ),
    builder: (context, child) => UpdateBar(child: child!),
    home: const AccessScreen(),
  );
}

class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key});
  @override
  State<AccessScreen> createState() => _AccessState();
}

class _AccessState extends State<AccessScreen> {
  static const storage = FlutterSecureStorage();
  final code = TextEditingController();
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    _login(restore: true);
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _login({bool restore = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final token = restore
          ? await storage.read(key: 'access')
          : code.text.trim();
      if (token != null && token.isNotEmpty) {
        await ApiService.login(token);
        if (!restore) await storage.write(key: 'access', value: token);
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
        return;
      }
    } on FormatException {
      error = 'Código inválido. Confira e tente novamente.';
    } catch (_) {
      error = 'Não foi possível entrar. Verifique a conexão e tente novamente.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            children: [
              const Icon(Icons.home_outlined, size: 60, color: Colors.indigo),
              const SizedBox(height: 16),
              Text(
                'Controle de Herança',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 28),
              if (busy)
                const CircularProgressIndicator()
              else ...[
                TextField(
                  controller: code,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Código de acesso',
                    border: const OutlineInputBorder(),
                    errorText: error,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _login(),
                  child: const Text('Entrar'),
                ),
                if (error != null)
                  TextButton(
                    onPressed: () => _login(restore: true),
                    child: const Text('Tentar com o código salvo'),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
