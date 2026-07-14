import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/debouncer.dart';
import '../../common/widgets/vault_card.dart';
import '../../common/widgets/vault_header.dart';
import '../providers/vault_provider.dart';

class VaultHomeScreen extends StatefulWidget {
  const VaultHomeScreen({super.key});

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen> {
  final _searchController = TextEditingController();
  final _debouncer = Debouncer();
  final _scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<VaultProvider>(context, listen: false).loadItems(refresh: true);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      Provider.of<VaultProvider>(context, listen: false).loadMore();
    }
  }

  static const _categories = [
    {'key': null, 'label': 'All', 'icon': Icons.grid_view_rounded},
    {'key': 'chat', 'label': 'Chat', 'icon': Icons.chat_bubble_outline_rounded},
    {
      'key': 'credential',
      'label': 'Credential',
      'icon': Icons.vpn_key_outlined,
    },
    {'key': 'password', 'label': 'Password', 'icon': Icons.password_rounded},
    {
      'key': 'note',
      'label': 'Note',
      'icon': Icons.sticky_note_2_outlined,
    },
  ];

  static const _categoryColors = {
    'chat': VaultColors.chat,
    'credential': VaultColors.credential,
    'password': VaultColors.password,
    'note': VaultColors.note,
  };

  static const _categoryIcons = {
    'chat': Icons.chat_bubble_outline_rounded,
    'credential': Icons.vpn_key_outlined,
    'password': Icons.password_rounded,
    'note': Icons.sticky_note_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaultColors.backgroundDark,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [VaultColors.primaryDark, VaultColors.backgroundDark],
            stops: [0.0, 0.4],
          ),
        ),
        child: Column(
          children: [
            VaultHeader(
              title: 'My Vault',
              subtitle: 'Your encrypted secrets',
              trailing: GestureDetector(
                onTap: () => _showAddOptions(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: VaultColors.surfaceDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: VaultColors.borderDark),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: VaultColors.textSecondary,
                  ),
                ),
              ),
            ),
            _buildSearchBar(),
            _buildCategoryFilters(),
            Expanded(child: _buildVaultList()),
          ],
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Container(
          decoration: BoxDecoration(
            color: VaultColors.surfaceDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: VaultColors.borderDark),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => _debouncer.run(
              () => context.read<VaultProvider>().setSearch(v.isEmpty ? null : v),
            ),
            style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search vault items...',
              hintStyle: GoogleFonts.inter(
                color: VaultColors.textMuted,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: VaultColors.textMuted,
                size: 20,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: VaultColors.textMuted,
                        size: 18,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        context.read<VaultProvider>().setSearch(null);
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.transparent,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return Consumer<VaultProvider>(
      builder: (context, provider, _) {
        return SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final isSelected = provider.selectedCategory == cat['key'];
              final catKey = cat['key'] as String?;
              final chipColor = catKey != null
                  ? (_categoryColors[catKey] ?? VaultColors.accent)
                  : VaultColors.accent;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                child: FilterChip(
                  label: Text(
                    cat['label'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : VaultColors.textSecondary,
                    ),
                  ),
                  avatar: Icon(
                    cat['icon'] as IconData,
                    size: 16,
                    color: isSelected ? Colors.white : VaultColors.textMuted,
                  ),
                  selected: isSelected,
                  onSelected: (_) =>
                      provider.setCategory(cat['key'] as String?),
                  selectedColor: chipColor,
                  backgroundColor: VaultColors.surfaceDark,
                  side: BorderSide(
                    color: isSelected ? chipColor : VaultColors.borderDark,
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildVaultList() {
    return Consumer<VaultProvider>(
      builder: (context, provider, _) {
        if (provider.state == VaultState.loading && provider.items.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(
              color: VaultColors.accent,
              strokeWidth: 2.5,
            ),
          );
        }
        if (provider.items.isEmpty) {
          return _buildEmptyState();
        }
        return RefreshIndicator(
          color: VaultColors.accent,
          backgroundColor: VaultColors.surfaceDark,
          onRefresh: () => provider.loadItems(refresh: true),
          child: GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            itemCount: provider.items.length + (provider.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == provider.items.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(
                      color: VaultColors.accent,
                      strokeWidth: 2,
                    ),
                  ),
                );
              }
              final item = provider.items[index];
              return _buildAnimatedCard(
                index: index,
                id: item.id,
                title: item.title,
                category: item.category,
                date: item.createdAt.toLocal().toString().substring(0, 10),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAnimatedCard({
    required int index,
    required String id,
    required String title,
    required String category,
    required String date,
  }) {
    return TweenAnimationWidget<int>(
      key: ValueKey('$id-$index'),
      index: index,
      builder: (context, child) => child,
      child: _buildVaultCard(id: id, title: title, category: category, date: date),
    );
  }

  Widget _buildVaultCard({
    required String id,
    required String title,
    required String category,
    required String date,
  }) {
    final color = _categoryColors[category] ?? VaultColors.accent;
    final icon = _categoryIcons[category] ?? Icons.lock_outline_rounded;

    return VaultCard(
      onTap: () => context.push('/vault/$id'),
      padding: const EdgeInsets.all(14),
      color: VaultColors.cardDark,
      border: Border.all(
        color: VaultColors.borderDark.withValues(alpha: 0.6),
        width: 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 10,
                  color: color.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 4),
                Text(
                  date,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: color.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: child,
            ),
          );
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: VaultColors.primaryLight.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                  color: VaultColors.accent.withValues(alpha: 0.15),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.shield_outlined,
                size: 44,
                color: VaultColors.accent.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Your Vault is Empty',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the button below to add\nyour first secure item',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: VaultColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _showAddOptions,
      backgroundColor: VaultColors.primary,
      foregroundColor: Colors.white,
      elevation: 4,
      icon: const Icon(Icons.add_rounded, size: 22),
      label: Text(
        'Secure',
        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    );
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: VaultColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VaultColors.borderDark,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                _buildOptionTile(
                  icon: Icons.add_circle_outline_rounded,
                  title: 'New Vault Item',
                  subtitle: 'Create a new secure item',
                  color: VaultColors.accent,
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/vault/add');
                  },
                ),
                const SizedBox(height: 6),
                _buildOptionTile(
                  icon: Icons.image_outlined,
                  title: 'Encode Image',
                  subtitle: 'Hide data inside an image',
                  color: VaultColors.gold,
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/vault/encode');
                  },
                ),
                const SizedBox(height: 6),
                _buildOptionTile(
                  icon: Icons.key_rounded,
                  title: 'Decode Image',
                  subtitle: 'Extract hidden data from image',
                  color: VaultColors.note,
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/vault/decode');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(
          fontSize: 12,
          color: VaultColors.textSecondary,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}

class TweenAnimationWidget<T> extends StatelessWidget {
  final int index;
  final Widget Function(BuildContext, Widget) builder;
  final Widget child;

  const TweenAnimationWidget({
    super.key,
    required this.index,
    required this.builder,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 350 + (index.clamp(0, 10) * 60)),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: builder(context, child),
          ),
        );
      },
      child: child,
    );
  }
}
