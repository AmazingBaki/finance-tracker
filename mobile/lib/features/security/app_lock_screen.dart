import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_controller.dart';
import 'security_controller.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _enteredPin = '';
  static const int _pinLength = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final security = context.read<SecurityController>();
      security.clearError();
      if (security.isBiometricsEnabled && security.isBiometricsAvailable) {
        security.authenticateWithBiometrics();
      }
    });
  }

  void _onDigitPressed(String digit) async {
    final security = context.read<SecurityController>();
    if (security.isLockedOut) return;

    if (_enteredPin.length < _pinLength) {
      setState(() {
        _enteredPin += digit;
      });

      if (_enteredPin.length == _pinLength) {
        final pinToVerify = _enteredPin;
        final ok = await security.verifyPin(pinToVerify);
        if (!ok && mounted) {
          setState(() {
            _enteredPin = '';
          });
        }
      }
    }
  }

  void _onDeletePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final security = context.watch<SecurityController>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(flex: 1),

              // App Logo / Lock Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsRegular.lock,
                  size: 48,
                  color: theme.primaryColor,
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Введите PIN-код',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              if (security.errorMessage != null)
                Text(
                  security.errorMessage!,
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                )
              else
                Text(
                  'Для доступа к вашим финансам',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),

              const SizedBox(height: 28),

              // PIN Indicator Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (index) {
                  final filled = index < _enteredPin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? theme.primaryColor : Colors.transparent,
                      border: Border.all(
                        color: filled
                            ? theme.primaryColor
                            : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),

              const Spacer(flex: 2),

              // Keypad
              _buildKeypad(security),

              const Spacer(flex: 1),

              // Logout alternative
              TextButton(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Забыли PIN-код?'),
                      content: const Text(
                        'Чтобы сбросить PIN-код, потребуется выйти из аккаунта и войти снова по логину и паролю.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Отмена'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Выйти'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true && context.mounted) {
                    security.unlock();
                    await context.read<AuthController>().logout();
                  }
                },
                child: Text(
                  'Забыли PIN-код? Выйти из аккаунта',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(SecurityController security) {
    return Column(
      children: [
        _buildKeypadRow(['1', '2', '3']),
        const SizedBox(height: 16),
        _buildKeypadRow(['4', '5', '6']),
        const SizedBox(height: 16),
        _buildKeypadRow(['7', '8', '9']),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Biometric button
            if (security.isBiometricsEnabled && security.isBiometricsAvailable)
              _buildActionButton(
                icon: PhosphorIconsRegular.fingerprint,
                onTap: () => security.authenticateWithBiometrics(),
                tooltip: 'Вход по биометрии',
              )
            else
              const SizedBox(width: 72, height: 72),

            _buildDigitButton('0'),

            _buildActionButton(
              icon: PhosphorIconsRegular.backspace,
              onTap: _onDeletePressed,
              tooltip: 'Удалить',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildDigitButton(d)).toList(),
    );
  }

  Widget _buildDigitButton(String digit) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onDigitPressed(digit),
        customBorder: const CircleBorder(),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300),
          ),
          alignment: Alignment.center,
          child: Text(
            digit,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(width: 72, height: 72, child: Icon(icon, size: 28)),
      ),
    );
  }
}
