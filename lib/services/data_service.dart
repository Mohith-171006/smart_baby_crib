import 'dart:convert';
import 'package:http/http.dart' as http;

class DataService {
  final String baseUrl = "http://192.168.1.100"; // ESP32 IP address

  Future<List<Map<String, String>>> fetchAlerts() async {
    final response = await http.get(Uri.parse("$baseUrl/alerts"));
    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      return data.map<Map<String, String>>((item) => {
        "type": item["type"],
        "time": item["time"],
        "status": item["status"]
      }).toList();
    } else {
      throw Exception("Failed to load alerts");
    }
  }

  Future<List<Map<String, String>>> fetchHistory() async {
    final response = await http.get(Uri.parse("$baseUrl/history"));
    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      return data.map<Map<String, String>>((item) => {
        "type": item["type"],
        "time": item["time"],
        "status": item["status"]
      }).toList();
    } else {
      throw Exception("Failed to load history");
    }
  }
}
