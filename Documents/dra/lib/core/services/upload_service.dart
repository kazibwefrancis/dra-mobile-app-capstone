import 'dart:io';
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../constants/api_constants.dart';

class UploadService {
  final ApiClient _apiClient;

  UploadService(this._apiClient);

  Future<String> uploadImage(File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await _apiClient.postMultipart(
      ApiConstants.uploads,
      formData: formData,
    );

    return response.data['url'] as String;
  }

  Future<List<String>> uploadImages(List<File> files) async {
    final urls = <String>[];
    for (final file in files) {
      final url = await uploadImage(file);
      urls.add(url);
    }
    return urls;
  }
}
