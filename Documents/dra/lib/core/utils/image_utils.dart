import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../constants/api_constants.dart';

class ImageUtils {
  static Future<File> compressImage(File file) async {
    // Read image
    final bytes = await file.readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    
    if (image == null) return file;

    // Resize if too large
    if (image.width > AppConstants.maxImageDimension || 
        image.height > AppConstants.maxImageDimension) {
      if (image.width > image.height) {
        image = img.copyResize(image, width: AppConstants.maxImageDimension);
      } else {
        image = img.copyResize(image, height: AppConstants.maxImageDimension);
      }
    }

    // Compress
    final compressedBytes = img.encodeJpg(image, quality: 85);
    
    // Check if under size limit
    final sizeInMB = compressedBytes.length / (1024 * 1024);
    if (sizeInMB > AppConstants.maxImageSizeMB) {
      // Further compress
      int quality = 70;
      Uint8List finalBytes = compressedBytes;
      
      while ((finalBytes.length / (1024 * 1024)) > AppConstants.maxImageSizeMB && quality > 20) {
        finalBytes = img.encodeJpg(image, quality: quality);
        quality -= 10;
      }
      
      // Save compressed image
      final tempDir = await getTemporaryDirectory();
      final tempPath = '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final compressedFile = File(tempPath);
      await compressedFile.writeAsBytes(finalBytes);
      return compressedFile;
    }

    // Save compressed image
    final tempDir = await getTemporaryDirectory();
    final tempPath = '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final compressedFile = File(tempPath);
    await compressedFile.writeAsBytes(compressedBytes);
    return compressedFile;
  }

  static Future<List<File>> compressImages(List<File> files) async {
    final compressed = <File>[];
    for (final file in files) {
      compressed.add(await compressImage(file));
    }
    return compressed;
  }
}
