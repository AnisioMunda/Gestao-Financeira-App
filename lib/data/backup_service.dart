import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart' show Rect;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/finance_store.dart';

/// Exporta/importa todos os dados num ficheiro JSON.
///
/// Como os dados vivem apenas no telefone, o backup é a única forma de os
/// recuperar depois de reinstalar a aplicação ou mudar de telefone.
class BackupService {
  const BackupService(this.store);

  final FinanceStore store;

  /// [origin] é a área do botão que abriu a partilha (obrigatório no iPad).
  Future<void> export({Rect? origin}) async {
    final data = await store.exportAll();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File(p.join(dir.path, 'gest_financ_backup_$stamp.json'));
    await file.writeAsString(const JsonEncoder.withIndent(' ').convert(data));
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'Backup Gestão Financeira',
      sharePositionOrigin: origin,
    ));
  }

  /// Devolve `false` se o utilizador cancelou a escolha do ficheiro.
  Future<bool> import() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return false;
    final content = await files.first.xFile.readAsString();
    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      throw const FormatException('O ficheiro escolhido não é um JSON válido.');
    }
    if (decoded is! Map) throw const FormatException('Formato de backup inválido.');
    await store.importAll(Map<String, Object?>.from(decoded));
    return true;
  }
}
