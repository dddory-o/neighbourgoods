import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../widgets/common.dart';
import '../orders/my_orders_screen.dart';
import '../purchases/purchases_screen.dart';

class CommunitiesScreen extends ConsumerWidget {
  const CommunitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final communities = ref.watch(communitiesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My communities'),
        actions: [
          IconButton(
            tooltip: 'My requests',
            icon: const Icon(Icons.receipt_long),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: communities.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(communitiesProvider),
        ),
        data: (list) => list.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'You are not in a community yet.\nJoin with an invitation code or create your own.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(communitiesProvider.future),
                child: ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = list[i];
                    return ListTile(
                      title: Text(c.name),
                      subtitle: Text(
                        [
                          '${c.memberCount} members',
                          c.isOrganiser ? 'Organiser' : 'Resident',
                          if (c.isOrganiser && c.inviteCode != null)
                            'Invite code: ${c.inviteCode}',
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PurchasesScreen(community: c),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          builder: (sheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.vpn_key),
                  title: const Text('Join with a code'),
                  onTap: () {
                    Navigator.pop(sheet);
                    _join(context, ref);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.group_add),
                  title: const Text('Create a community'),
                  onTap: () {
                    Navigator.pop(sheet);
                    _create(context, ref);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final code = await askText(
      context,
      title: 'Join a community',
      label: 'Invitation code',
    );
    if (code == null) return;
    try {
      await ref.read(communityRepositoryProvider).join(code);
      ref.invalidate(communitiesProvider);
    } catch (e) {
      if (context.mounted) showMessage(context, e.toString());
    }
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await askText(
      context,
      title: 'Create a community',
      label: 'Community name',
    );
    if (name == null) return;
    try {
      await ref.read(communityRepositoryProvider).create(name, '');
      ref.invalidate(communitiesProvider);
    } catch (e) {
      if (context.mounted) showMessage(context, e.toString());
    }
  }
}
