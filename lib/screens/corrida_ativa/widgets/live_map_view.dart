import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../theme/app_theme.dart';

class LiveMapView extends StatelessWidget {
  final List<Map<String, double>> path;

  const LiveMapView({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primaryContainer),
              SizedBox(height: 16),
              Text(
                "Aguardando sinal de GPS...",
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final startPoint = LatLng(path.first['lat']!, path.first['lng']!);
    final currentPoint = LatLng(path.last['lat']!, path.last['lng']!);

    return FlutterMap(
      options: MapOptions(initialCenter: currentPoint, initialZoom: 16),
      children: [
        TileLayer(
          urlTemplate:
              'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.example.keepuntildown',
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: path.map((p) => LatLng(p['lat']!, p['lng']!)).toList(),
              strokeWidth: 5,
              color: const Color(0xFFFC5200),
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            // Start Green dot
            Marker(
              point: startPoint,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
            // Current user position glowing blue/Volt dot
            Marker(
              point: currentPoint,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryContainer.withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
