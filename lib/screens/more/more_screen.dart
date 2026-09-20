import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'about_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'vets_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _push(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(children: [
        ListTile(
          leading: CircleAvatar(child: Text((user?.fullName.isNotEmpty ?? false) ? user!.fullName[0].toUpperCase() : '?')),
          title: Text(user?.fullName ?? ''),
          subtitle: Text(user?.email ?? ''),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _push(context, const ProfileScreen()),
        ),
        const Divider(),
        ListTile(leading: const Icon(Icons.notifications_outlined), title: const Text('Notifications'), onTap: () => _push(context, const NotificationsScreen())),
        ListTile(
          leading: const Icon(Icons.local_hospital_outlined),
          title: const Text('Find a vet'),
          subtitle: const Text('Contact a vet clinic directly'),
          onTap: () => _push(context, const VetsScreen()),
        ),
        const Divider(),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('About DogSkin'), onTap: () => _push(context, const AboutScreen(slug: 'about'))),
        ListTile(leading: const Icon(Icons.health_and_safety_outlined), title: const Text('Medical disclaimer'), onTap: () => _push(context, const AboutScreen(slug: 'disclaimer'))),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: () async {
            if (await confirmDialog(context, title: 'Sign out?', message: 'You can sign in again any time.', confirm: 'Sign out')) {
              await auth.logout();
            }
          },
        ),
      ]),
    );
  }
}
