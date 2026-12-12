import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/theme.dart';
import 'auth_provider.dart';

class SessionGate extends StatelessWidget {
  const SessionGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final failed =
        auth.state == AuthState.restoreFailed ||
        auth.state == AuthState.clearFailed;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.confirmation_number_rounded,
                  size: 54,
                  color: InkColors.purple,
                ),
                const SizedBox(height: 18),
                if (!failed)
                  const CircularProgressIndicator(
                    semanticsLabel: 'Comprobando sesión',
                  )
                else ...[
                  Text(auth.message ?? '', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: auth.state == AuthState.clearFailed
                        ? () => auth.logout()
                        : auth.restore,
                    child: const Text('Reintentar'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    await auth.login(_email.text, _password.text);
    if (mounted && auth.state == AuthState.authenticated) {
      TextInput.finishAutofillContext(shouldSave: false);
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.state == AuthState.authenticating;
    final compact =
        MediaQuery.sizeOf(context).height < 680 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkStatus,
      child: Scaffold(
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [
              BrandHeader(
                child: Container(
                  alignment: Alignment.center,
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    compact ? 24 : 55,
                    24,
                    compact ? 40 : 74,
                  ),
                  child: const Column(
                    children: [
                      EventGoLogo(size: 46),
                      SizedBox(height: 10),
                      Text(
                        'Vive nuevas experiencias',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 510),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, compact ? 24 : 44, 24, 24),
                    child: AutofillGroup(
                      onDisposeAction: AutofillContextAction.cancel,
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '¡Bienvenido de nuevo!',
                              style: titleStyle(28),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Inicia sesión para continuar',
                              style: TextStyle(
                                color: InkColors.muted,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 32),
                            const _Label('Correo electrónico'),
                            TextFormField(
                              key: const Key('email'),
                              controller: _email,
                              enabled: !busy,
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                hintText: 'nombre@correo.com',
                                prefixIcon: Icon(Icons.mail_outline_rounded),
                              ),
                              validator: (value) =>
                                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                      .hasMatch(value?.trim() ?? '')
                                  ? null
                                  : 'Ingresa un correo válido.',
                            ),
                            const SizedBox(height: 22),
                            const _Label('Contraseña'),
                            TextFormField(
                              key: const Key('password'),
                              controller: _password,
                              scrollPadding: const EdgeInsets.only(bottom: 115),
                              enabled: !busy,
                              textInputAction: TextInputAction.done,
                              obscureText: _hidden,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                hintText: 'Ingresa tu contraseña',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _hidden = !_hidden),
                                  tooltip: _hidden
                                      ? 'Mostrar contraseña'
                                      : 'Ocultar contraseña',
                                  icon: Icon(
                                    _hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Ingresa tu contraseña.'
                                  : null,
                            ),
                            if (auth.message != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    auth.message!,
                                    style: const TextStyle(
                                      color: InkColors.error,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 30),
                            FilledButton(
                              key: const Key('submit'),
                              onPressed: busy ? null : _submit,
                              child: busy
                                  ? const SizedBox.square(
                                      dimension: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        semanticsLabel: 'Iniciando sesión',
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Iniciar sesión',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        SizedBox(width: 12),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 21,
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: 36),
                            ExcludeSemantics(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Flexible(
                                    child: SizedBox(
                                      width: 38,
                                      child: Divider(),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'EventGo',
                                    style: titleStyle(
                                      15,
                                      color: InkColors.muted,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Flexible(
                                    child: SizedBox(
                                      width: 38,
                                      child: Divider(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
  );
}
