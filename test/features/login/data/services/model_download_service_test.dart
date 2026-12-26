import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

void main() {
  test('model metadata pins one exact E2B file and its SHA-256', () {
    expect(ModelDownloadService.expectedModelBytes, 2481831936);
    expect(
      ModelDownloadService.expectedModelSha256,
      '3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415',
    );
    expect(ModelDownloadService.modelFileName, 'gemma-4-E2B-it.litertlm');
    expect(
      ModelDownloadService.defaultModelUrl,
      contains('c6a1202a829ddd234650c1adaebfa7215c935c8b'),
    );
  });

  test('SHA-256 helper streams a file correctly', () async {
    final directory = await Directory.systemTemp.createTemp(
      'basa-model-hash-test-',
    );
    addTearDown(() async {
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    final file = File('${directory.path}/fixture');
    await file.writeAsString('abc');
    expect(
      await ModelDownloadService.sha256File(file),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });
}
