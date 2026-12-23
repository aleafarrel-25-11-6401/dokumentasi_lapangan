import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isPermissionDenied = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final status = await mintaIzinKamera();
    if (status == StatusIzin.ditolak || status == StatusIzin.ditolakPermanen) {
      setState(() {
        _isPermissionDenied = true;
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal inisialisasi kamera: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    try {
      final XFile file = await _controller!.takePicture();
      if (!mounted) return;

      final fotoBaru = FotoDokumentasi.dariPath(file.path);
      context.read<DokumentasiProvider>().tambahFoto(fotoBaru);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto berhasil disimpan ke galeri')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isPermissionDenied) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pratinjau Kamera')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Izin kamera ditolak. Silakan izinkan akses kamera melalui pengaturan aplikasi untuk menggunakan fitur ini.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _isCameraInitialized && _controller != null
          ? Center(child: CameraPreview(_controller!))
          : const Center(child: CircularProgressIndicator()),
      floatingActionButton: _isCameraInitialized
          ? FloatingActionButton(
              onPressed: _ambilFoto,
              child: const Icon(Icons.camera_alt),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
