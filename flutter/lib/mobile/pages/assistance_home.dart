import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common.dart';
import '../../consts.dart';
import '../../models/platform_model.dart';
import 'assistance_ui.dart';

const isAssistanceControl = appFlavor == 'control';
const assistanceTitle = isAssistanceControl
    ? 'FleetDesk Assistance Control'
    : 'FleetDesk Assistance';

class AssistanceHome extends StatefulWidget {
  const AssistanceHome({super.key});

  @override
  State<AssistanceHome> createState() => _AssistanceHomeState();
}

class _AssistanceHomeState extends State<AssistanceHome>
    with WidgetsBindingObserver {
  final server = gFFI.serverModel;
  AssistanceMode? mode;
  Set<Access> granted = {};
  bool starting = false;
  bool running = false;
  Timer? refreshId;
  String technician = '';

  @override
  void initState() {
    super.initState();
    if (isAssistanceControl) {
      bind.mainGetMyId().then((value) {
        if (mounted) setState(() => technician = value);
      });
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    gFFI.ffiModel.updateEventListener(gFFI.sessionId, '');
    server.addListener(onServer);
    refresh();
  }

  @override
  void dispose() {
    refreshId?.cancel();
    server.removeListener(onServer);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    final status =
        await platformFFI.invokeMethodWithResult<Map>('assistance_status');
    if (!mounted || status == null) return;
    setState(() {
      granted = {
        for (final item in Access.values)
          if (status[item.name] == true) item
      };
    });
    server.changeStatue('input', granted.contains(Access.input));
    if (running && status['running'] != true) {
      server.changeStatue('media', false);
    } else if (status['running'] == true && !running) {
      mode = status['control'] == true
          ? AssistanceMode.control
          : AssistanceMode.view;
      server.changeStatue('media', true);
      server.updateClientState();
    }
  }

  void onServer() {
    if (server.mediaOk && !running && mode != null) {
      running = true;
      starting = false;
      server.fetchID();
      refreshId =
          Timer.periodic(const Duration(seconds: 3), (_) => server.fetchID());
    } else if (running && !server.mediaOk) {
      running = false;
      refreshId?.cancel();
      mode = null;
      granted = {};
      if (server.clients.isNotEmpty) server.closeAll();
    }
    if (server.inputOk) {
      granted.add(Access.input);
    } else {
      granted.remove(Access.input);
    }
    if (running && mode == AssistanceMode.control && !server.inputOk) {
      stop();
      return;
    }
    setState(() {});
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> request(Access item) async {
    if (starting) return;
    switch (item) {
      case Access.input:
        AndroidPermissionManager.startAction(kActionAccessibilitySettings);
      case Access.notifications:
        if (!await gFFI.invokeMethod('notification_settings')) {
          message(
              'Ouvrez les notifications de FleetDesk Assistance dans les réglages Android.');
        }
      case Access.capture:
        if (!await gFFI.invokeMethod('prepare_capture')) {
          message(
              'Capture refusée. Touchez « Capture d’écran » pour réessayer.');
        }
        await refresh();
    }
  }

  Future<void> start() async {
    if (starting || mode == null) return;
    setState(() => starting = true);
    final launched = await gFFI.invokeMethod('start_assistance', mode!.control);
    if (launched && starting) {
      // The service reports readiness asynchronously after Android validates the grant.
      await Future<void>.delayed(const Duration(seconds: 4));
    }
    if (!mounted || !starting) return;
    await refresh();
    if (!mounted || running) return;
    setState(() => starting = false);
    message('Démarrage impossible. Vérifiez les autorisations et réessayez.');
  }

  Future<void> stop() async {
    await server.stopService();
    if (mounted) await refresh();
  }

  void back() {
    if (starting) return;
    if (running) {
      stop();
    } else {
      gFFI.invokeMethod('clear_capture');
      setState(() {
        mode = null;
        granted = {};
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isAssistanceControl) {
      return AssistanceFrame(
          title: assistanceTitle,
          child: ControlForm(
            technician: technician,
            connect: (id) =>
                connect(context, id, loginMethod: 'request-approval'),
          ));
    }
    final choice = mode;
    if (choice == null) {
      return AssistanceFrame(
          title: assistanceTitle,
          child: ModePicker(choose: (value) {
            setState(() => mode = value);
            refresh();
          }));
    }
    final peer = server.clients.where((c) => !c.disconnected).firstOrNull;
    final id = server.serverId.text.replaceAll(' ', '');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: AssistanceFrame(
        title: choice.title,
        back: running ? null : back,
        child: running
            ? SessionPanel(
                mode: choice,
                phoneId:
                    server.connectStatus > 0 && RegExp(r'^\d+$').hasMatch(id)
                        ? id
                        : '',
                technician: peer?.peerId,
                connected: peer?.authorized ?? false,
                respond: (accept) {
                  if (peer != null &&
                      !peer.authorized &&
                      !peer.disconnected &&
                      server.clients.contains(peer)) {
                    server.sendLoginResponse(peer, accept);
                  }
                },
                stop: stop,
              )
            : PermissionList(
                mode: choice,
                granted: granted,
                request: request,
                start: starting ? null : start,
              ),
      ),
    );
  }
}
