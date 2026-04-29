import 'dart:convert';
import 'dart:io';

import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart' as path_provider;

final endpointStateStoreProvider = Provider<EndpointStateStore>((ref) {
  return EndpointStateStore();
});

class EndpointStateStore {
  EndpointStateStore({
    Future<Directory> Function()? getApplicationDocumentsDirectory,
  }) : _getApplicationDocumentsDirectory =
           getApplicationDocumentsDirectory ??
           path_provider.getApplicationDocumentsDirectory;

  final Future<Directory> Function() _getApplicationDocumentsDirectory;

  Future<EndpointState?> read() async {
    try {
      final file = await _stateFile();
      if (!await file.exists()) {
        return null;
      }

      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return EndpointState.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  Future<void> write(EndpointState state) async {
    try {
      final file = await _stateFile();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(state.toJson()));
    } on Object {
      return;
    }
  }

  Future<File> _stateFile() async {
    final directory = await _getApplicationDocumentsDirectory();
    return File(p.join(directory.path, 'endpoint_state.json'));
  }
}
