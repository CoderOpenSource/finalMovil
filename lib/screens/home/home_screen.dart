// lib/screens/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:sistema_creditos_app/screens/products/product_detail_screen.dart';
import '../../widgets/home/carousel_banner.dart';
import '../../widgets/recommendations/history_recommendations_strip.dart';
import '../../widgets/recommendations/discount_section.dart'; // 👈 nuevo

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _bgGradient = LinearGradient(
    begin: Alignment(0, -1),
    end: Alignment(0, 1),
    colors: [
      Color(0xFF0B1220),
      Color(0xFF0A0F1D),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // ✨ Banners del carrusel (URLs o assets locales)
    final banners = <String>[
      // Reemplaza por tus imágenes (CDN/Backend) o usa assets: 'assets/banners/cell_ar.png'
      'https://res.cloudinary.com/dkpuiyovk/image/upload/v1762024573/pngwing.com_1_o6ejih.png',
      'https://res.cloudinary.com/dkpuiyovk/image/upload/v1762024703/pngwing.com_2_djs9uc.png',
      'https://res.cloudinary.com/dkpuiyovk/image/upload/v1762024804/pngwing.com_3_mauuid.png',
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Carrusel
              Card(
                color: const Color(0xFF0F172A).withOpacity(0.9),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CarouselBanner.images(
                    imageUrls: banners,
                    height: 170,
                    onTapSlide: (i) {
                      // TODO: acción por banner (deep link, categoría, etc.)
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Tap en banner #$i')),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 🔥 Sección: Productos con descuento (titulo + "ver más" + strip)
              const DiscountSection(
                maxItems: 8, // muestra hasta 8 en el strip
                // pageSize: 24, // opcional
                // onTapItem: (p) { ... }, // opcional
              ),

              const SizedBox(height: 18),

              // Título + strip de historial
              const Text(
                'Basados en tu historial de compras',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),

              // Widget horizontal (usa recomendacionesApi.fetchHistorial)
HistoryRecommendationsStrip(
  maxItems: 10,
  onTap: (p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p)),
    );
  },

              ),
            ],
          ),
        ),
      ),
    );
  }
}
