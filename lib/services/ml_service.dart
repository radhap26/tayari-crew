import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models.dart';

class MlResult {
  final double prob;
  final int delayMin;
  final List<String> reasons;
  const MlResult(this.prob, this.delayMin, this.reasons);
}

/// OPTIONAL: calls the Python/FastAPI Random-Forest service from the earlier work.
/// Enabled only when the app is run with  --dart-define=ML_URL=http://<mac-ip>:8000
class MlService {
  static const String baseUrl = String.fromEnvironment('ML_URL', defaultValue: '');
  static bool get enabled => baseUrl.isNotEmpty;

  static Future<MlResult> predict(Flight f) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/predict'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'flight': {
              'flight_id': f.id,
              'flight_no': f.flightNo,
              'carrier': 'KQ',
              'origin': f.origin,
              'dest': f.dest,
              'dep_time': f.depTime.toUtc().toIso8601String(),
            }
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('ML server answered ${res.statusCode}');
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return MlResult(
      (j['delay_probability'] as num).toDouble(),
      (j['expected_delay_minutes'] as num).toInt(),
      (j['reasons'] as List).map((e) => e.toString()).toList(),
    );
  }
}
