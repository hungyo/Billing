import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../widgets/store_profile_form.dart';
import 'backup_screen.dart';
import 'rates_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = app.profile!;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage:
                  app.logoFile != null ? FileImage(app.logoFile!) : null,
              child: app.logoFile == null
                  ? const Icon(Icons.diamond_outlined)
                  : null,
            ),
            title: Text(p.brandName),
            subtitle: Text('GSTIN ${p.gstin}'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text('Store profile'),
            subtitle:
                const Text('Brand, logo, GST, address, invoice & bank details'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const _EditProfileScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup & restore'),
            subtitle: const Text('Save all data to a file, or restore from one'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const BackupScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.currency_rupee),
            title: const Text("Today's metal rates"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RatesScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.numbers),
            title: const Text('Next invoice number'),
            subtitle: Text(app.peekNextInvoiceNumber()),
          ),
        ],
      ),
    );
  }
}

class _EditProfileScreen extends StatelessWidget {
  const _EditProfileScreen();

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Store profile')),
      body: StoreProfileForm(
        initial: app.profile,
        currentLogo: app.logoFile,
        submitLabel: 'Save changes',
        onSubmit: (r) async {
          await app.saveProfile(r.profile,
              newLogo: r.newLogo, removeLogo: r.removeLogo);
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Profile saved')));
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }
}
