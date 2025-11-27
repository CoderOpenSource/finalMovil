import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/users/users_api.dart';
import 'login_view.dart';

class VerifyCodeView extends StatefulWidget {
  final String email;
  const VerifyCodeView({super.key, required this.email});

  @override
  State<VerifyCodeView> createState() => _VerifyCodeViewState();
}

class _VerifyCodeViewState extends State<VerifyCodeView> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _resending = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Ingresa los 6 dígitos del código');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final ok = await usersApi.verifyCode(
        email: widget.email,
        codigo: code,
      );

      if (!mounted) return;

      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cuenta verificada. Ahora puedes iniciar sesión.',
            ),
          ),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginView()),
        );
      } else {
        setState(() => _error = 'No se pudo verificar el código');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      await usersApi.resendCode(email: widget.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Te enviamos un nuevo código')),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const colors = _CellARColors();
    final bgCard = colors.surface.withOpacity(0.9);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [Color(0xFF0B1220), Color(0xFF0A0F1D)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: const Alignment(-1, -1),
                          end: const Alignment(1, 1),
                          colors: [colors.primary, colors.primaryDark],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.primary.withOpacity(0.25),
                            blurRadius: 30,
                            spreadRadius: 2,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -16,
                            bottom: -16,
                            child: Opacity(
                              opacity: 0.18,
                              child: Icon(
                                Icons.verified_rounded,
                                size: 190,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                const _LogoBox(),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Verificar cuenta",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        widget.email,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Card principal
                    Card(
                      color: bgCard,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Introduce el código enviado a tu correo",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              _LabeledField(
                                label: "Código de verificación",
                                child: Column(
                                  children: [
                                    OtpCodeInput(
                                      length: 6,
                                      onCompleted: (code) {
                                        _codeCtrl.text = code;
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),

                              if (_error != null) ...[
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: Color(0xFFFF6B6B),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _loading ? null : _verify,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.cta,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _loading
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          "Verificar y continuar",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 10),
                              TextButton.icon(
                                onPressed: _resending ? null : _resend,
                                icon: _resending
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_rounded,
                                        color: Colors.white70,
                                        size: 18,
                                      ),
                                label: const Text(
                                  "Reenviar código",
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),

                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => const LoginView(),
                                    ),
                                  );
                                },
                                child: const Text(
                                  "Volver a iniciar sesión",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    const _FooterChips(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ---------- OTP Input (auto-avance, pegar, backspace simple) ---------- */

class OtpCodeInput extends StatefulWidget {
  final int length;
  final void Function(String code) onCompleted;
  final double boxSize;
  final EdgeInsets boxPadding;
  final TextStyle? textStyle;

  const OtpCodeInput({
    super.key,
    this.length = 6,
    required this.onCompleted,
    this.boxSize = 48,
    this.boxPadding = const EdgeInsets.symmetric(horizontal: 6),
    this.textStyle,
  });

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _nodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _nodes = List.generate(widget.length, (_) => FocusNode());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_nodes.isNotEmpty) _nodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _notifyIfCompleted() {
    final code = _controllers.map((c) => c.text).join();
    if (code.length == widget.length) {
      widget.onCompleted(code);
    }
  }

  void _handlePaste(String value, int index) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;

    int i = index;
    for (int k = 0; k < digits.length && i < widget.length; k++, i++) {
      _controllers[i].text = digits[k];
    }

    if (i < widget.length) {
      _nodes[i].requestFocus();
    } else {
      _nodes.last.unfocus();
    }
    _notifyIfCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final txtStyle = widget.textStyle ??
        Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.length, (i) {
        return Padding(
          padding: widget.boxPadding,
          child: SizedBox(
            width: widget.boxSize,
            height: widget.boxSize,
            child: TextField(
              controller: _controllers[i],
              focusNode: _nodes[i],
              textAlign: TextAlign.center,
              style: txtStyle,
              keyboardType: TextInputType.number,
              maxLength: 1,
              decoration: const InputDecoration(
                counterText: '',
                filled: true,
                fillColor: Color(0x1AFFFFFF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: Color(0x1FFFFFFF)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: Color(0x1FFFFFFF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide:
                      BorderSide(color: Color(0xFFFF4D9A), width: 1.6),
                ),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6), // para capturar pegados
              ],
              onChanged: (val) {
                // Pegó varios dígitos
                if (val.length > 1) {
                  _handlePaste(val, i);
                  return;
                }

                if (val.isNotEmpty) {
                  // Avanzar
                  if (i + 1 < widget.length) {
                    _nodes[i + 1].requestFocus();
                  } else {
                    _nodes[i].unfocus();
                  }
                } else {
                  // Si quedó vacío y no es el primero, retroceder
                  if (i > 0) {
                    _nodes[i - 1].requestFocus();
                  }
                }
                _notifyIfCompleted();
              },
              onTap: () {
                final t = _controllers[i].text;
                _controllers[i].selection =
                    TextSelection(baseOffset: 0, extentOffset: t.length);
              },
            ),
          ),
        );
      }),
    );
  }
}

/* ---------- UI Auxiliares ---------- */

class _FooterChips extends StatelessWidget {
  const _FooterChips();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            _ChipInfo(
              icon: Icons.local_shipping_outlined,
              text: "Envíos 24h",
            ),
            _ChipInfo(
              icon: Icons.verified_user_outlined,
              text: "Pagos seguros",
            ),
            _ChipInfo(
              icon: Icons.view_in_ar_rounded,
              text: "Vista AR",
            ),
            _ChipInfo(
              icon: Icons.workspace_premium_outlined,
              text: "Garantía oficial",
            ),
          ],
        ),
        SizedBox(height: 10),
        Center(
          child: Text(
            "© 2025 Cell AR • Tu tienda tech",
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _CellARColors {
  const _CellARColors();
  Color get primary => const Color(0xFF00C2FF);
  Color get primaryDark => const Color(0xFF0066CC);
  Color get accent => const Color(0xFFFF4D9A);
  Color get cta => const Color(0xFF00FFA3);
  Color get surface => const Color(0xFF0F172A);
}

class _LogoBox extends StatelessWidget {
  const _LogoBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      width: 66,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: const Icon(
        Icons.smartphone_rounded,
        color: Colors.white,
        size: 36,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

InputDecoration _inputDecoration({
  required String hint,
  required IconData icon,
  required _CellARColors colors,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.white38),
    prefixIcon: Icon(icon, color: Colors.white70),
    filled: true,
    fillColor: Colors.white.withOpacity(0.05),
    contentPadding:
        const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.accent, width: 1.6),
    ),
  );
}

class _ChipInfo extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ChipInfo({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
