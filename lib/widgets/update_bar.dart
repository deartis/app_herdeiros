import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

Map<String, dynamic>? newerApk(Map<String, dynamic> release, int current) {
  for (final asset in release['assets'] as List) {
    final match = RegExp(
      r'^herdeiros-([0-9]+)\.apk$',
    ).firstMatch(asset['name']);
    if (match == null) continue;
    final build = int.parse(match[1]!);
    final digest = asset['digest'] ?? '';
    if (build > current && RegExp(r'^sha256:[a-f0-9]{64}$').hasMatch(digest)) {
      return {
        'build': build,
        'url': asset['browser_download_url'],
        'digest': digest.substring(7),
      };
    }
  }
  return null;
}

class UpdateBar extends StatefulWidget {
  const UpdateBar({super.key, required this.child});
  final Widget child;
  static final check = ValueNotifier(0);
  @override
  State<UpdateBar> createState() => _UpdateState();
}

class _UpdateState extends State<UpdateBar> {
  static const channel = MethodChannel('herdeiros/update');
  Map<String, dynamic>? apk;
  Timer? timer;
  String state = 'idle';
  int percent = 0;
  bool busy = false;
  String? notice;
  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      UpdateBar.check.addListener(manual);
      run('check');
    }
  }

  void manual() => run('manual');
  @override
  void dispose() {
    timer?.cancel();
    UpdateBar.check.removeListener(manual);
    super.dispose();
  }

  Future<void> run(String action) async {
    if (busy) return;
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      if (action == 'clear' || action == 'start') {
        await channel.invokeMethod(action, apk);
        apk = null;
      }
      if (action == 'install') {
        final opened = await channel.invokeMethod<bool>('install');
        if (opened == false) notice = 'Autorize e toque em Instalar novamente.';
        return;
      }
      final status = (await channel.invokeMapMethod<String, dynamic>(
        'status',
      ))!;
      state = status['state'];
      percent = status['percent'];
      timer?.cancel();
      if (state == 'downloading') {
        timer = Timer(const Duration(seconds: 1), () => run('poll'));
      } else if (state == 'idle' && action != 'clear') {
        final response = await http
            .get(
              Uri.parse(
                'https://api.github.com/repos/deartis/app_herdeiros/releases/latest',
              ),
              headers: {'User-Agent': 'Herdeiros-Android'},
            )
            .timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) throw const HttpException('GitHub');
        apk = newerApk(jsonDecode(response.body), status['current']);
        if (apk != null) {
          state = 'available';
        } else if (action == 'manual') {
          notice = 'Aplicativo atualizado.';
        }
      }
    } catch (_) {
      if (action != 'check') {
        notice = action == 'install'
            ? 'Não foi possível instalar. Descarte e baixe novamente.'
            : 'Falha ao verificar atualização.';
        if (action == 'poll') state = 'failed';
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      } else {
        timer?.cancel();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final downloading = state == 'downloading';
    final message =
        notice ??
        switch (state) {
          'downloading' =>
            percent < 0
                ? 'Baixando atualização…'
                : 'Baixando atualização · $percent%',
          'ready' => 'Atualização pronta',
          'available' => 'Nova versão disponível',
          'failed' => 'Falha no download',
          _ => '',
        };
    return Column(
      children: [
        Expanded(child: widget.child),
        if (message.isNotEmpty)
          Material(
            color: Colors.indigo.shade50,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (downloading)
                    LinearProgressIndicator(
                      value: percent < 0 ? null : (percent / 100).clamp(0, 1),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Row(
                      children: [
                        Expanded(child: Text(message)),
                        if (state == 'available' || state == 'ready')
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => run(
                                    state == 'ready' ? 'install' : 'start',
                                  ),
                            child: Text(
                              state == 'ready' ? 'Instalar' : 'Baixar',
                            ),
                          ),
                        IconButton(
                          tooltip: downloading ? 'Cancelar download' : 'Fechar',
                          onPressed: busy ? null : () => run('clear'),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
