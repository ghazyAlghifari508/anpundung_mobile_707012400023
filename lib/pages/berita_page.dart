import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/berita_cubit.dart';
import '../models/berita_model.dart';
import '../widgets/anpundung_widgets.dart';
import '../widgets/berita_card.dart';

/// Halaman daftar berita anti-pungli Kota Bandung dengan tab tersimpan & pencarian.
class BeritaPage extends StatefulWidget {
  const BeritaPage({super.key});

  @override
  State<BeritaPage> createState() => _BeritaPageState();
}

class _BeritaPageState extends State<BeritaPage> {
  final _searchController = TextEditingController();
  bool _onlySaved = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Berita & Informasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => context.read<BeritaCubit>().loadBerita(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari berita atau edukasi pungli...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Berita'),
                      selected: !_onlySaved,
                      onSelected: (_) => setState(() => _onlySaved = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Tersimpan'),
                      selected: _onlySaved,
                      onSelected: (_) => setState(() => _onlySaved = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<BeritaCubit, BeritaState>(
              builder: (context, state) {
                if (state is BeritaLoading || state is BeritaInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is BeritaError) {
                  return StateMessageCard(
                    icon: Icons.cloud_off_rounded,
                    title: 'Gagal Memuat Berita',
                    message: state.message,
                    actionLabel: 'Coba Lagi',
                    onAction: () => context.read<BeritaCubit>().loadBerita(),
                  );
                }
                if (state is BeritaLoaded) {
                  final source = _onlySaved
                      ? state.savedList
                      : state.beritaList;
                  final query = _searchController.text.trim().toLowerCase();
                  final filtered = query.isEmpty
                      ? source
                      : source
                            .where(
                              (b) =>
                                  b.title.toLowerCase().contains(query) ||
                                  b.content.toLowerCase().contains(query),
                            )
                            .toList();

                  if (filtered.isEmpty) {
                    return StateMessageCard(
                      icon: Icons.newspaper_outlined,
                      title: _onlySaved
                          ? 'Belum Ada Berita Tersimpan'
                          : 'Berita Tidak Ditemukan',
                      message: _onlySaved
                          ? 'Simpan artikel penting dengan mengetuk ikon bookmark pada berita.'
                          : 'Coba ubah kata kunci pencarian Anda.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => context.read<BeritaCubit>().loadBerita(),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return BeritaCard(
                          berita: item,
                          isSaved: state.isSaved(item.id),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BeritaDetailPage(berita: item),
                            ),
                          ),
                          onToggleSave: () =>
                              context.read<BeritaCubit>().toggleSaved(item),
                        );
                      },
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Halaman detail artikel berita anti-pungli.
class BeritaDetailPage extends StatelessWidget {
  final BeritaModel berita;

  const BeritaDetailPage({super.key, required this.berita});

  @override
  Widget build(BuildContext context) {
    final imgUrl = berita.resolvedImageUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Berita')),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (imgUrl != null)
            SizedBox(
              height: 220,
              width: double.infinity,
              child: Image.network(
                imgUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppTheme.softBlue,
                  child: const Icon(Icons.newspaper_rounded, size: 64),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      berita.title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      berita.content,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: AppTheme.subtitleColor(context),
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
