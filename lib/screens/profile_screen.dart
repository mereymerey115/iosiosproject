import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/recipe_store.dart';
import '../widgets/cooking_animation.dart';
import 'add_recipe_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text(
                'Profile',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
            ),
            if (store.isLoggedIn) const _ProfileCard() else const _AuthForm(),
            const SizedBox(height: 20),
            const _SettingsCard(),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  Future<void> _edit(BuildContext context) async {
    final store = context.read<RecipeStore>();
    final user = store.user!;

    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _EditProfileDialog(name: user.name, bio: user.bio),
    );

    if (result != null) {
      await store.updateProfile(name: result.$1, bio: result.$2);
    }
  }

  Future<void> _logOut(BuildContext context) async {
    final store = context.read<RecipeStore>();

    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Your recipes stay saved on this device. '
              'Log in again to see them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (sure == true) await store.logOut();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final user = store.user!;
    final colors = Theme.of(context).colorScheme;
    final since = user.createdAt;

    Widget stat(String value, String label) {
      return Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: colors.primary,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Hero(
              tag: 'profile-avatar',
              child: Container(
                width: 92,
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.tertiary],
                  ),
                ),
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    fontSize: 34,
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(user.email, style: TextStyle(color: colors.onSurfaceVariant)),
            if (user.bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(user.bio, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 6),
            Text(
              'Cooking with us since '
                  '${since.day.toString().padLeft(2, '0')}.'
                  '${since.month.toString().padLeft(2, '0')}.${since.year}',
              style: const TextStyle(fontSize: 12),
            ),
            const Divider(height: 32),
            Row(
              children: [
                stat('${store.myRecipes.length}', 'My recipes'),
                stat('${store.favoritesCount}', 'Favorites'),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AddRecipeScreen()),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add recipe'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: () => _logOut(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Log out'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  final String name;
  final String bio;

  const _EditProfileDialog({required this.name, required this.bio});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _bio = TextEditingController(text: widget.bio);

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bio,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'About me'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop(context, (_name.text, _bio.text));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _bio = TextEditingController();

  late bool _signUp;
  bool _hidePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final store = context.read<RecipeStore>();
    _signUp = !store.hasAccount;
    _email.text = store.savedEmail;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    final store = context.read<RecipeStore>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _error = null);

    try {
      if (_signUp) {
        await store.signUp(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          bio: _bio.text,
        );
      } else {
        await store.logIn(_email.text, _password.text);
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text('Welcome, ${store.user?.name ?? 'chef'}! 👩‍🍳'),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecipeStore>();
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CookingAnimation(
                action: CookAction.serve,
                size: 120,
                showLabel: false,
              ),
              const SizedBox(height: 8),
              Text(
                _signUp ? 'Create your chef profile' : 'Welcome back, chef',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              const Text(
                'A profile is needed to add your own recipes.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Sign up')),
                  ButtonSegment(value: false, label: Text('Log in')),
                ],
                selected: {_signUp},
                onSelectionChanged: (value) => setState(() {
                  _signUp = value.first;
                  _error = null;
                }),
              ),
              const SizedBox(height: 16),
              if (_signUp) ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => (value ?? '').trim().length < 2
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.alternate_email),
                ),
                validator: (value) {
                  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch((value ?? '').trim());
                  return ok ? null : 'Enter a valid email';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                    icon: Icon(
                      _hidePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                ),
                validator: (value) => (value ?? '').length < 6
                    ? 'At least 6 characters'
                    : null,
              ),
              if (_signUp) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'About me (optional)',
                    prefixIcon: Icon(Icons.restaurant_menu),
                  ),
                ),
                if (store.hasAccount) ...[
                  const SizedBox(height: 8),
                  Text(
                    'A profile already exists on this device. '
                        'Signing up will replace it.',
                    style: TextStyle(color: colors.error, fontSize: 12),
                  ),
                ],
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _error == null
                    ? const SizedBox(height: 16)
                    : Padding(
                  key: ValueKey(_error),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              FilledButton(
                onPressed: store.authBusy ? null : _submit,
                child: store.authBusy
                    ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(_signUp ? 'Create profile' : 'Log in'),
              ),
              const SizedBox(height: 10),
              const Text(
                '🔒 Your password is never stored — only its hash, kept with '
                    'the session token in the secure storage of the phone '
                    '(Keychain / KeyStore).',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard();

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<RecipeStore, bool>((store) => store.isDark);

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark theme'),
            subtitle: const Text('Saved on the device, loaded before start'),
            value: isDark,
            onChanged: (_) => context.read<RecipeStore>().toggleTheme(),
          ),
          const ListTile(
            leading: Icon(Icons.link),
            title: Text('Deep links'),
            subtitle: Text('kitchen://recipe/1 opens a recipe'),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_outlined),
            title: Text('Recipes API'),
            subtitle: Text('themealdb.com — recipes with videos')
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Culinary Kitchen'),
            subtitle: Text('Version 1.1.0'),
          ),
        ],
      ),
    );
  }
}