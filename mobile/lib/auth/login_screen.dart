import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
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
  const LoginScreen({super.key, this.registering = false});
  final bool registering;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hidden = true, _confirmationHidden = true;
  String? _error;

  bool get registering => widget.registering;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _switchForm() {
    FocusScope.of(context).unfocus();
    if (registering) {
      context.pop();
    } else {
      setState(() => _error = null);
      _password.clear();
      context.go('/login/registro');
    }
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.state != AuthState.signedOut) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (_form.currentState?.validate() != true) return;
    final error = registering
        ? await auth.register(_name.text, _email.text, _password.text)
        : await auth.login(_email.text, _password.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else if (auth.state == AuthState.authenticated) {
      TextInput.finishAutofillContext(shouldSave: false);
      _password.clear();
      _confirmation.clear();
    }
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Ingresa tu contraseña.';
    if (!registering) return null;
    if (value.trim().isEmpty || value.runes.length < 8) {
      return 'Usa al menos 8 caracteres. Evita usar solo espacios.';
    }
    if (utf8.encode(value).length > 72) {
      return 'La contraseña es demasiado larga. Usa menos caracteres.';
    }
    return null;
  }

  Widget _passwordField(bool busy, {bool confirm = false}) {
    final hidden = confirm ? _confirmationHidden : _hidden;
    final next = registering && !confirm;
    final action = hidden ? 'Mostrar' : 'Ocultar';
    return TextFormField(
      key: Key(confirm ? 'confirmPassword' : 'password'),
      controller: confirm ? _confirmation : _password,
      scrollPadding: const EdgeInsets.only(bottom: 115),
      enabled: !busy,
      textInputAction: next ? TextInputAction.next : TextInputAction.done,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        registering ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onFieldSubmitted: next ? null : (_) => _submit(),
      decoration: InputDecoration(
        hintText: confirm
            ? 'Repite tu contraseña'
            : registering
            ? 'Mínimo 8 caracteres'
            : 'Ingresa tu contraseña',
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          onPressed: busy
              ? null
              : () => setState(() {
                  if (confirm) {
                    _confirmationHidden = !hidden;
                  } else {
                    _hidden = !hidden;
                  }
                }),
          tooltip: confirm ? '$action confirmación' : '$action contraseña',
          icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
      validator: confirm
          ? (value) => value == _password.text && _password.text.isNotEmpty
                ? null
                : 'Las contraseñas no coinciden.'
          : _validatePassword,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.state == AuthState.authenticating;
    final compact =
        registering ||
        MediaQuery.sizeOf(context).height < 680 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: !busy,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: darkStatus,
        child: Scaffold(
          body: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              children: [
                _AccessHeader(
                  registering: registering,
                  compact: compact,
                  onBack: busy ? null : _switchForm,
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 510),
                    padding: EdgeInsets.fromLTRB(24, compact ? 24 : 44, 24, 24),
                    child: AutofillGroup(
                      onDisposeAction: AutofillContextAction.cancel,
                      child: _buildForm(
                        busy,
                        _error ?? (registering ? null : auth.message),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(bool busy, String? error) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            registering ? 'Crea tu cuenta' : '¡Bienvenido de nuevo!',
            style: titleStyle(28),
          ),
          if (!registering) ...[
            const SizedBox(height: 8),
            const Text(
              'Inicia sesión para continuar',
              style: TextStyle(color: InkColors.muted, fontSize: 16),
            ),
            const SizedBox(height: 32),
          ] else ...[
            const SizedBox(height: 20),
            const _Label('Nombre completo'),
            TextFormField(
              key: const Key('name'),
              controller: _name,
              enabled: !busy,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                hintText: 'Tu nombre y apellido',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                final name = (value ?? '').trim().replaceAll(
                  RegExp(r'\s+'),
                  ' ',
                );
                if (name.runes.length < 2 || name.runes.length > 80) {
                  return 'Ingresa un nombre de 2 a 80 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],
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
            validator: (value) {
              final email = value?.trim() ?? '';
              return email.length <= 254 &&
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                  ? null
                  : 'Ingresa un correo válido.';
            },
          ),
          SizedBox(height: registering ? 16 : 22),
          const _Label('Contraseña'),
          _passwordField(busy),
          if (registering) ...[
            const SizedBox(height: 16),
            const _Label('Confirmar contraseña'),
            _passwordField(busy, confirm: true),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: const TextStyle(color: InkColors.error),
                ),
              ),
            ),
          SizedBox(height: registering ? 24 : 30),
          FilledButton(
            key: const Key('submit'),
            onPressed: busy ? null : _submit,
            child: busy
                ? SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      color: InkColors.purple,
                      strokeWidth: 2.5,
                      semanticsLabel: registering
                          ? 'Creando cuenta'
                          : 'Iniciando sesión',
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          registering ? 'Crear cuenta' : 'Iniciar sesión',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.arrow_forward_rounded, size: 21),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                registering ? '¿Ya tienes cuenta?' : '¿No tienes cuenta?',
                style: const TextStyle(color: InkColors.muted),
              ),
              TextButton(
                key: Key(registering ? 'backToLogin' : 'openRegister'),
                onPressed: busy ? null : _switchForm,
                child: Text(
                  registering ? 'Iniciar sesión' : 'Crear cuenta',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccessHeader extends StatelessWidget {
  const _AccessHeader({
    required this.registering,
    required this.compact,
    required this.onBack,
  });
  final bool registering, compact;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => BrandHeader(
    child: registering
        ? Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            child: Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  tooltip: 'Volver a iniciar sesión',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const Expanded(child: Center(child: EventGoLogo(size: 32))),
                const SizedBox(width: 48),
              ],
            ),
          )
        : Container(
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
  );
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
