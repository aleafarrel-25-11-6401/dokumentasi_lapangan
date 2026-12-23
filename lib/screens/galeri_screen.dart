import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _selectedIds = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortOption = 'Terbaru';

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
    });
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
    });
  }

  Future<void> _konfirmasiHapusBanyak(BuildContext context) async {
    final provider = context.read<DokumentasiProvider>();
    final count = _selectedIds.length;
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus $count foto yang dipilih?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (hasil == true && mounted) {
      provider.hapusBanyak(_selectedIds);
      _clearSelection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count foto berhasil dihapus')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat =
        context.watch<DokumentasiProvider>().sedangMemuat;
    final isSelectionMode = _selectedIds.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: isSelectionMode
            ? Text('${_selectedIds.length} terpilih')
            : const Text('Dokumentasi Lapangan'),
        backgroundColor: isSelectionMode ? Colors.blue : Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              )
            : null,
        actions: [
          if (isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _konfirmasiHapusBanyak(context),
            )
          else
            PopupMenuButton<String>(
              icon: const Icon(Icons.sort),
              onSelected: (value) {
                setState(() {
                  _sortOption = value;
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'Terbaru', child: Text('Terbaru')),
                const PopupMenuItem(value: 'Terlama', child: Text('Terlama')),
                const PopupMenuItem(value: 'A-Z', child: Text('A-Z')),
                const PopupMenuItem(value: 'Z-A', child: Text('Z-A')),
              ],
            ),
        ],
      ),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();

          var processedList = provider.daftarFoto.where((foto) {
            return foto.judul.toLowerCase().contains(_searchQuery);
          }).toList();

          processedList.sort((a, b) {
            switch (_sortOption) {
              case 'Terlama': return a.waktuAmbil.compareTo(b.waktuAmbil);
              case 'A-Z': return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
              case 'Z-A': return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
              case 'Terbaru':
              default:
                return b.waktuAmbil.compareTo(a.waktuAmbil);
            }
          });

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Cari foto...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (processedList.isEmpty)
                const Expanded(child: Center(child: Text('Tidak ada hasil pencarian')))
              else
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: processedList.length,
                    itemBuilder: (context, indeks) {
                      final foto = processedList[indeks];
                      return _itemGaleri(context, provider, foto);
                    },
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: isSelectionMode
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
      BuildContext context,
      DokumentasiProvider provider,
      FotoDokumentasi foto,
      ) {
    final isSelected = _selectedIds.contains(foto.id);
    final isSelectionMode = _selectedIds.isNotEmpty;

    return Dismissible(
      key: ValueKey(foto.id),
      direction: isSelectionMode ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        isSelected: isSelected,
        onTap: () {
          if (isSelectionMode) {
            _toggleSelection(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () {
          if (!isSelectionMode) {
            _toggleSelection(foto.id);
          } else {
            _tampilkanOpsi(context, provider, foto);
          }
        },
      ),
    );
  }
  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }
  Future<bool> _konfirmasiHapus(
      BuildContext context,
      FotoDokumentasi foto,
      ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }
  void _tampilkanOpsi(
      BuildContext context,
      DokumentasiProvider provider,
      FotoDokumentasi foto,
      ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Lihat Detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaDetail(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Ubah Judul'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tampilkanDialogUbahJudul(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Hapus Foto'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final yakin = await _konfirmasiHapus(context, foto);
                if (yakin) provider.hapusFoto(foto.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _tampilkanDialogUbahJudul(BuildContext context, FotoDokumentasi foto) {
    final controller = TextEditingController(text: foto.judul);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Judul Foto'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Judul Baru',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              final judulBaru = controller.text.trim();
              if (judulBaru.isNotEmpty) {
                context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
                Navigator.of(dialogContext).pop();
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const KameraPreviewScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _tambahFoto(
      BuildContext context, {
        required bool dariKamera,
      }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin ditolak. Aktifkan izin untuk melanjutkan.',
          ),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(
      BuildContext context,
      ) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
              'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}
