import 'package:flutter/material.dart';
import '../../services/users/users_api.dart';
import 'verify_code_view.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _ciCtrl = TextEditingController();
  final _celularCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();

  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _lastNameCtrl.dispose();
    _ciCtrl.dispose();
    _celularCtrl.dispose();
    _direccionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // 🔹 Valida TODOS los campos
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final email = _emailCtrl.text.trim();

      final res = await usersApi.registerClient(
        email: email,
        username: _userCtrl.text.trim(),
        password: _passCtrl.text,
        firstName: _nameCtrl.text.trim(),
        // ahora son requeridos, así que no mandamos null
        lastName: _lastNameCtrl.text.trim(),
        ci: _ciCtrl.text.trim(),
        celular: _celularCtrl.text.trim(),
        direccion: _direccionCtrl.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Registro procesado')),
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VerifyCodeView(email: res['email'] ?? email),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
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
                                Icons.view_in_ar_rounded,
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
                                const Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Cell AR",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        "Crea tu cuenta para comprar con vista AR",
                                        style: TextStyle(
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

                    // Card Form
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
                          autovalidateMode:
                              AutovalidateMode.onUserInteraction, // 🔹
                          child: Column(
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Crear cuenta",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Nombre
                              _LabeledField(
                                label: "Nombre",
                                child: TextFormField(
                                  controller: _nameCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "Tu nombre",
                                    icon: Icons.person_outline_rounded,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu nombre";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Apellido
                              _LabeledField(
                                label: "Apellido",
                                child: TextFormField(
                                  controller: _lastNameCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "Tu apellido",
                                    icon: Icons.person_outline,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu apellido";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Correo
                              _LabeledField(
                                label: "Correo electrónico",
                                child: TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "tucorreo@dominio.com",
                                    icon: Icons.alternate_email_rounded,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu correo";
                                    }
                                    final email = v.trim();
                                    if (!email.contains('@') ||
                                        !email.contains('.')) {
                                      return "Ingresa un correo válido";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Usuario
                              _LabeledField(
                                label: "Usuario",
                                child: TextFormField(
                                  controller: _userCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "tu-usuario",
                                    icon: Icons.badge_outlined,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa un nombre de usuario";
                                    }
                                    if (v.trim().length < 3) {
                                      return "Mínimo 3 caracteres";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // CI
                              _LabeledField(
                                label: "CI",
                                child: TextFormField(
                                  controller: _ciCtrl,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "Tu cédula / carnet",
                                    icon: Icons.credit_card_rounded,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu CI";
                                    }
                                    if (v.trim().length < 4) {
                                      return "CI demasiado corto";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Celular
                              _LabeledField(
                                label: "Celular",
                                child: TextFormField(
                                  controller: _celularCtrl,
                                  keyboardType: TextInputType.phone,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "Tu número de celular",
                                    icon: Icons.phone_iphone_rounded,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu número de celular";
                                    }
                                    if (v.trim().length < 7) {
                                      return "Número de celular inválido";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Dirección
                              _LabeledField(
                                label: "Dirección",
                                child: TextFormField(
                                  controller: _direccionCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "Calle, número, zona...",
                                    icon: Icons.location_on_outlined,
                                    colors: colors,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return "Ingresa tu dirección";
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Contraseña
                              _LabeledField(
                                label: "Contraseña",
                                child: TextFormField(
                                  controller: _passCtrl,
                                  obscureText: _obscure,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _inputDecoration(
                                    hint: "••••••••",
                                    icon: Icons.lock_outline_rounded,
                                    colors: colors,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_rounded
                                            : Icons.visibility_off_rounded,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return "Ingresa una contraseña";
                                    }
                                    if (v.length < 6) {
                                      return "Mínimo 6 caracteres";
                                    }
                                    return null;
                                  },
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

                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _loading ? null : _submit,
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
                                          "Crear cuenta",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    "¿Ya tienes cuenta?",
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                  TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => Navigator.of(context).pop(),
                                    child: const Text(
                                      "Iniciar sesión",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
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

/* ---------- UI Auxiliares locales ---------- */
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
