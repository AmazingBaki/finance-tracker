import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'security_controller.dart';
import 'widgets/change_password_sheet.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = context.read<SecurityController>();
      ctrl.clearError();
      ctrl.loadSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final security = context.watch<SecurityController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Безопасность')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section 1: App Lock & PIN
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade50,
                      child: Icon(
                        PhosphorIconsRegular.mapPin,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    title: const Text(
                      'PIN-код приложения',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      security.isPinSet ? 'Установлен' : 'Отключен',
                    ),
                    trailing: Switch(
                      value: security.isPinSet,
                      onChanged: (val) {
                        if (val) {
                          _showSetPinDialog(context);
                        } else {
                          _showRemovePinDialog(context);
                        }
                      },
                    ),
                  ),

                  if (security.isPinSet) ...[
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const SizedBox(width: 40),
                      title: const Text('Сменить PIN-код'),
                      trailing: const Icon(PhosphorIconsRegular.caretRight),
                      onTap: () => _showChangePinDialog(context),
                    ),

                    if (security.isBiometricsAvailable) ...[
                      const Divider(indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: CircleAvatar(
                          backgroundColor: Colors.teal.shade50,
                          child: Icon(
                            PhosphorIconsRegular.fingerprint,
                            color: Colors.teal.shade700,
                          ),
                        ),
                        title: const Text(
                          'Вход по биометрии',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Использовать Touch ID / Face ID'),
                        value: security.isBiometricsEnabled,
                        onChanged: (val) => security.setBiometricsEnabled(val),
                      ),
                    ],

                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange.shade50,
                        child: Icon(
                          PhosphorIconsRegular.timer,
                          color: Colors.orange.shade700,
                        ),
                      ),
                      title: const Text(
                        'Автоблокировка',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(_autoLockLabel(security.autoLockSeconds)),
                      trailing: const Icon(PhosphorIconsRegular.caretRight),
                      onTap: () => _showAutoLockPicker(context, security),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Section 2: Password
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.purple.shade50,
                child: Icon(
                  PhosphorIconsRegular.password,
                  color: Colors.purple.shade700,
                ),
              ),
              title: const Text(
                'Пароль аккаунта',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Сменить текущий пароль'),
              trailing: const Icon(PhosphorIconsRegular.caretRight),
              onTap: () => _showChangePasswordDialog(context),
            ),
          ),
          const SizedBox(height: 16),

          // Section 3: Active Sessions
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Активные сессии',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (security.sessions.length > 1)
                        TextButton(
                          onPressed: () => _confirmLogoutAll(context),
                          child: const Text(
                            'Выйти со всех',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (security.isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (security.sessions.isEmpty)
                    const Text(
                      'Нет информации о сессиях',
                      style: TextStyle(color: Colors.grey),
                    )
                  else
                    ...security.sessions.map((session) {
                      final isCurrent = session.isCurrent;
                      final dateStr = _formatDate(session.createdAt);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              session.deviceName.toLowerCase().contains(
                                        'pad',
                                      ) ||
                                      session.deviceName.toLowerCase().contains(
                                        'tablet',
                                      )
                                  ? PhosphorIconsRegular.deviceTablet
                                  : PhosphorIconsRegular.deviceMobile,
                              color: isCurrent ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        session.deviceName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (isCurrent) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            'Это устройство',
                                            style: TextStyle(
                                              color: Colors.green.shade800,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    'Вход: $dateStr',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isCurrent)
                              IconButton(
                                icon: const Icon(
                                  PhosphorIconsRegular.trash,
                                  color: Colors.red,
                                ),
                                tooltip: 'Завершить сессию',
                                onPressed: () async {
                                  await security.revokeSession(session.id);
                                },
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('d MMM y, HH:mm', 'ru').format(dt);
    } catch (_) {
      try {
        final dt = DateTime.parse(raw).toLocal();
        return DateFormat('dd.MM.yyyy HH:mm').format(dt);
      } catch (_) {
        return raw;
      }
    }
  }

  String _autoLockLabel(int seconds) {
    switch (seconds) {
      case 0:
        return 'Сразу при сворачивании';
      case 60:
        return 'Через 1 минуту';
      case 300:
        return 'Через 5 минут';
      case 900:
        return 'Через 15 минут';
      case -1:
      default:
        return 'Никогда';
    }
  }

  void _showAutoLockPicker(BuildContext context, SecurityController security) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Время до автоблокировки',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const Divider(height: 1),
              _buildAutoLockOption(ctx, security, 'Сразу при сворачивании', 0),
              _buildAutoLockOption(ctx, security, 'Через 1 минуту', 60),
              _buildAutoLockOption(ctx, security, 'Через 5 минут', 300),
              _buildAutoLockOption(ctx, security, 'Через 15 минут', 900),
              _buildAutoLockOption(ctx, security, 'Никогда', -1),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAutoLockOption(
    BuildContext ctx,
    SecurityController security,
    String label,
    int seconds,
  ) {
    return ListTile(
      title: Text(label),
      trailing: security.autoLockSeconds == seconds
          ? const Icon(PhosphorIconsRegular.check, color: Colors.green)
          : null,
      onTap: () {
        security.setAutoLockSeconds(seconds);
        Navigator.pop(ctx);
      },
    );
  }

  void _showSetPinDialog(BuildContext context) {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Установка PIN-кода'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Новый PIN (4 цифры)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Повторите PIN',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final nav = Navigator.of(ctx);
                if (pinController.text.length != 4) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('PIN должен состоять из 4 цифр'),
                    ),
                  );
                  return;
                }
                if (pinController.text != confirmController.text) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('PIN-коды не совпадают')),
                  );
                  return;
                }

                await context.read<SecurityController>().setPin(
                  pinController.text,
                );
                if (mounted) nav.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('PIN-код успешно установлен')),
                );
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );
  }

  void _showChangePinDialog(BuildContext context) {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Смена PIN-кода'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Текущий PIN',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: newController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Новый PIN',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Повторите новый PIN',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final nav = Navigator.of(ctx);
                final security = context.read<SecurityController>();
                final valid = await security.verifyPin(oldController.text);
                if (!valid) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Неверный текущий PIN')),
                  );
                  return;
                }
                if (newController.text.length != 4 ||
                    newController.text != confirmController.text) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Новые PIN-коды не совпадают или длина не равна 4',
                      ),
                    ),
                  );
                  return;
                }

                await security.setPin(newController.text);
                if (mounted) nav.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('PIN-код успешно изменён')),
                );
              },
              child: const Text('Сменить'),
            ),
          ],
        );
      },
    );
  }

  void _showRemovePinDialog(BuildContext context) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Отключение PIN-кода'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Для отключения защиты введите текущий PIN-код:'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Текущий PIN',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final nav = Navigator.of(ctx);
                final ok = await context.read<SecurityController>().removePin(
                  controller.text,
                );
                if (!ok) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Неверный PIN-код')),
                  );
                  return;
                }
                if (mounted) nav.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('PIN-код отключён')),
                );
              },
              child: const Text('Отключить'),
            ),
          ],
        );
      },
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    ChangePasswordSheet.show(context);
  }

  void _confirmLogoutAll(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final security = context.read<SecurityController>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Выйти со всех устройств?'),
        content: const Text(
          'Все активные сессии на других устройствах будут завершены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await security.logoutAll();
      messenger.showSnackBar(
        const SnackBar(content: Text('Все остальные сессии успешно завершены')),
      );
    }
  }
}
