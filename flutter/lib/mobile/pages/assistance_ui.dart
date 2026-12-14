import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/formatter/id_formatter.dart';

const _ink = Color(0xff122948);
const _blue = Color(0xff174fce);
const _muted = Color(0xff485c77);
const _green = Color(0xff087353);
const _red = Color(0xffad2435);
const _body = TextStyle(fontSize: 16, height: 1.45, color: _muted);

enum AssistanceMode { view, control }

enum Access { notifications, input, capture }

extension ModeLabels on AssistanceMode {
  bool get control => this == AssistanceMode.control;
  String get title => control ? 'Contrôle à distance' : 'Partage d’écran';
  String get action =>
      control ? 'Donner le contrôle à distance' : 'Partager mon écran';
  List<Access> get required => [
        Access.notifications,
        if (control) Access.input,
        Access.capture,
      ];
}

class AssistanceFrame extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback? back;

  const AssistanceFrame(
      {super.key, required this.title, required this.child, this.back});

  @override
  Widget build(BuildContext context) {
    final content = Container(
      constraints: const BoxConstraints(maxWidth: 480),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.asset('assets/fleetdesk.png',
            width: back == null ? 76 : 50, excludeFromSemantics: true),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 28,
                  height: 1.16,
                  letterSpacing: -0.8,
                  color: _ink)),
        ),
        const SizedBox(height: 32),
        child,
      ]),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark
          .copyWith(statusBarColor: Colors.transparent),
      child: Theme(
        data: ThemeData.light(useMaterial3: true).copyWith(
          colorScheme:
              ColorScheme.fromSeed(seedColor: _blue).copyWith(primary: _blue),
        ),
        child: Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xfff8f2fc), Colors.white, Color(0xffe6f2ff)],
              ),
            ),
            child: SafeArea(
              child: Column(children: [
                if (back != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: back,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Retour'),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, size) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: size.maxHeight),
                        child: Center(child: content),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  final bool choice;
  const _Action(this.label, this.icon, this.onTap,
      {this.color = _blue, this.choice = false});

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: Size.fromHeight(choice ? 84 : 68),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        onPressed: onTap,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 25),
          const SizedBox(width: 12),
          Flexible(
            fit: choice ? FlexFit.tight : FlexFit.loose,
            child: Text(label, textAlign: TextAlign.center),
          ),
          if (choice) const SizedBox(width: 12),
        ]),
      );
}

class ModePicker extends StatelessWidget {
  final ValueChanged<AssistanceMode> choose;
  const ModePicker({super.key, required this.choose});

  @override
  Widget build(BuildContext context) => Column(children: [
        _Action('Je veux partager mon écran', Icons.screen_share_outlined,
            () => choose(AssistanceMode.view),
            choice: true),
        const SizedBox(height: 16),
        _Action('Je veux donner le contrôle à\u00a0distance',
            Icons.touch_app_outlined, () => choose(AssistanceMode.control),
            color: _ink, choice: true),
      ]);
}

class PermissionList extends StatelessWidget {
  final AssistanceMode mode;
  final Set<Access> granted;
  final ValueChanged<Access> request;
  final VoidCallback? start;

  const PermissionList(
      {super.key,
      required this.mode,
      required this.granted,
      required this.request,
      required this.start});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(
            mode.control
                ? 'Le technicien pourra voir votre écran et agir sur votre téléphone.'
                : 'Le technicien pourra voir votre écran, sans agir sur votre téléphone.',
            style: _body,
            textAlign: TextAlign.center),
        const SizedBox(height: 20),
        for (final item in mode.required) _row(item),
        const SizedBox(height: 14),
        if (mode.required.every(granted.contains))
          _Action(
              start == null ? 'Démarrage…' : mode.action,
              mode.control
                  ? Icons.touch_app_outlined
                  : Icons.screen_share_outlined,
              start)
        else
          const Text('Touchez chaque autorisation à activer.',
              style: _body, textAlign: TextAlign.center),
      ]);

  Widget _row(Access item) {
    final (label, hint) = switch (item) {
      Access.notifications => (
          'Notifications',
          'Pour retrouver et arrêter la session.'
        ),
      Access.input => (
          'Accessibilité',
          'Activez « FleetDesk Assistance (contrôle) » dans les services installés.'
        ),
      Access.capture => ('Capture d’écran', 'Uniquement pour cette session.'),
    };
    final ok = granted.contains(item);
    final color = ok ? _green : _blue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
                color: ok ? const Color(0xff9ad9c4) : const Color(0xffd5e0ef))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => request(item),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Icon(
                    ok
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,
                    color: color),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(label,
                          style: const TextStyle(
                              color: _ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(ok ? 'Accès autorisé' : 'À autoriser',
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.w600)),
                      if (!ok)
                        Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(hint,
                                style: _body.copyWith(fontSize: 14))),
                    ])),
                const Icon(Icons.chevron_right, color: _muted),
              ])),
        ),
      ),
    );
  }
}

class SessionPanel extends StatelessWidget {
  final AssistanceMode mode;
  final String phoneId;
  final String? technician;
  final bool connected;
  final ValueChanged<bool> respond;
  final VoidCallback stop;

  const SessionPanel(
      {super.key,
      required this.mode,
      required this.phoneId,
      this.technician,
      required this.connected,
      required this.respond,
      required this.stop});

  @override
  Widget build(BuildContext context) => Column(children: [
        if (technician == null && phoneId.isEmpty) ...[
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          const Text(
              'Connexion au serveur…\nVérifiez votre connexion Internet.',
              textAlign: TextAlign.center,
              style: _body),
        ] else ...[
          Text(
              technician == null ? 'ID de votre téléphone' : 'ID du technicien',
              style: _body),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 14),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: _ink, borderRadius: BorderRadius.circular(20)),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(formatID(technician ?? phoneId),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 34,
                        letterSpacing: 1.3))),
          ),
          if (technician == null)
            const Text(
                'Communiquez cet ID à votre technicien, puis validez sa demande ici.',
                style: _body,
                textAlign: TextAlign.center)
          else if (connected)
            Text(
                mode.control
                    ? 'Ce technicien peut contrôler votre téléphone.'
                    : 'Ce technicien voit votre écran en lecture seule.',
                style: _body.copyWith(color: _green),
                textAlign: TextAlign.center)
          else ...[
            Text(
                mode.control
                    ? 'Autoriser ce technicien à contrôler votre téléphone ?'
                    : 'Autoriser ce technicien à voir votre écran ?',
                style: _body.copyWith(color: _ink),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            const Text('Vérifiez son ID avec lui avant d’accepter.',
                style: _body, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            _Action('Accepter', Icons.check_rounded, () => respond(true)),
            const SizedBox(height: 12),
            _Action('Refuser', Icons.close_rounded, () => respond(false),
                color: _red),
          ],
        ],
        const SizedBox(height: 28),
        if (technician != null && !connected)
          TextButton(onPressed: stop, child: const Text('Arrêter la session'))
        else
          _Action('Arrêter la session', Icons.stop_circle_outlined, stop,
              color: _red),
      ]);
}

Widget? assistanceDialog(
    String type, String text, Future<String> Function() technicianId) {
  if (text == 'Closed manually by the peer') {
    return const Text(
        'La personne a refusé la demande ou a mis fin à la session.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 17));
  }
  if (type != 'wait-remote-accept-nook') return null;
  return FutureBuilder<String>(
    future: technicianId(),
    builder: (_, id) => Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('En attente d’accord',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
      if (id.data?.isNotEmpty == true) ...[
        const SizedBox(height: 16),
        const Text(
            'Communiquez votre ID à la personne pour qu’elle vérifie la demande.',
            textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FittedBox(
            child: Text(formatID(id.data!),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 24))),
      ],
    ]),
  );
}

class ControlForm extends StatefulWidget {
  final String technician;
  final ValueChanged<String> connect;
  const ControlForm(
      {super.key, required this.technician, required this.connect});

  @override
  State<ControlForm> createState() => _ControlFormState();
}

class _ControlFormState extends State<ControlForm> {
  final controller = IDTextEditingController();
  bool get valid =>
      RegExp(r'^[0-9]{6,12}$').hasMatch(controller.id) &&
      controller.id != widget.technician;

  void submit() {
    if (!valid) return;
    FocusScope.of(context).unfocus();
    widget.connect(controller.id);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        TextField(
          controller: controller,
          // The iPhone number pad has no Done key.
          onTapOutside: Theme.of(context).platform == TargetPlatform.iOS
              ? (_) => FocusScope.of(context).unfocus()
              : null,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.go,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
            IDTextInputFormatter()
          ],
          style: const TextStyle(
              color: _ink, fontSize: 24, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: 'ID du téléphone',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => submit(),
        ),
        const SizedBox(height: 16),
        _Action(
            'Se connecter', Icons.arrow_forward_rounded, valid ? submit : null),
        if (widget.technician.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Votre ID technicien · ${formatID(widget.technician)}',
              style: _body, textAlign: TextAlign.center),
        ],
      ]);
}
