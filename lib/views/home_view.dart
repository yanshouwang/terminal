import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pty/flutter_pty.dart';
import 'package:xterm/xterm.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final Terminal _terminal;
  late final TerminalController _terminalController;

  Pty? _pty;
  StreamSubscription? _ptyOutputSubscription;

  String get _shell {
    if (Platform.isMacOS || Platform.isLinux) {
      return Platform.environment['SHELL'] ?? 'bash';
    }
    if (Platform.isWindows) {
      return 'cmd.exe';
    }
    return 'sh';
  }

  _HomeViewState();

  @override
  void initState() {
    super.initState();
    _terminal = Terminal(
      onTitleChange: (title) {
        log('onTitleChange: $title');
      },
      onIconChange: (icon) {
        log('onIconChange: $icon');
      },
      onOutput: (output) {
        log('onOutput: $output');
        final pty = _pty;
        if (pty == null) return;
        final value = utf8.encode(output);
        pty.write(value);
      },
      onBell: () {
        log('onBell');
      },
      onResize: (width, height, pixelWidth, pixelHeight) {
        log('onResize: $width, $height, $pixelWidth, $pixelHeight');
        final pty = _pty;
        if (pty == null) return;
        final rows = height;
        final cols = width;
        pty.resize(rows, cols);
      },
      onPrivateOSC: (code, args) {
        log('onPrivateOSC: $code, $args');
      },
    );
    _terminalController = TerminalController();
    WidgetsBinding.instance.endOfFrame.then((_) {
      if (!mounted) return;
      _initPty();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TerminalView(
        _terminal,
        controller: _terminalController,
        autofocus: true,
        onSecondaryTapDown: (details, offset) async {
          log('onSecondaryTapDown: $details, $offset');
          final selection = _terminalController.selection;
          if (selection == null) {
            final data = await Clipboard.getData('text/plain');
            final text = data?.text;
            if (text == null) return;
            _terminal.paste(text);
          } else {
            final text = _terminal.buffer.getText(selection);
            _terminalController.clearSelection();
            final data = ClipboardData(text: text);
            await Clipboard.setData(data);
          }
        },
      ),
    );
  }

  @override
  void dispose() {
    _ptyOutputSubscription?.cancel();
    _pty?.kill();
    super.dispose();
  }

  void _initPty() {
    final pty = Pty.start(
      _shell,
      columns: _terminal.viewWidth,
      rows: _terminal.viewHeight,
    );

    _ptyOutputSubscription = utf8.decoder.bind(pty.output).listen((value) {
      log('pyt.output: $value');
      _terminal.write(value);
    });
    pty.exitCode.then((code) {
      log('pyt.exitCode: $code');
      _terminal.write('Exited with code $code');
    });
    _pty = pty;
  }
}
