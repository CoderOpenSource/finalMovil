// lib/services/marketing/campaigns_api.dart
import '../core/api_client.dart';
import '../../models/campaign.dart';

class CampaignsApi {
  const CampaignsApi();

  /// Obtiene TODAS las campañas y se queda solo con las activas y vigentes.
  ///
  /// Si más adelante haces un endpoint /campanas/activas/,
  /// aquí solo cambias el path.
  Future<List<Campaign>> activeNow() async {
    final data = await api.get('/campanas/'); // <-- o '/campanas/activas/'
    final list = (data as List?) ?? const [];

    final campaigns = list
        .map((e) => Campaign.fromJson(e as Map<String, dynamic>))
        .toList();

    return campaigns.where((c) => c.vigenteAhora).toList();
  }
}

const campaignsApi = CampaignsApi();
