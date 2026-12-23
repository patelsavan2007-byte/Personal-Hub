/// Strict RFC 4180 CSV encoder and decoder with UTF-8 BOM and formula-injection protection.
abstract final class CsvCodec {
  static const String utf8Bom = '\uFEFF';

  /// Escapes a single cell for CSV output.
  /// When [protectFormula] is true, text cells starting with =, +, -, or @ are prefixed with '.
  static String escapeCell(String raw, {bool protectFormula = true}) {
    var value = raw;
    if (protectFormula && value.isNotEmpty) {
      final first = value[0];
      if (first == '=' || first == '+' || first == '-' || first == '@') {
        value = "'$value";
      }
    }
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final doubled = value.replaceAll('"', '""');
    return '"$doubled"';
  }

  /// Encodes rows into RFC 4180 CSV with CRLF line endings and optional UTF-8 BOM.
  static String encode(
    List<List<String>> rows, {
    bool includeBom = true,
    Set<int> rawNumericColumns = const {},
  }) {
    final buf = StringBuffer();
    if (includeBom) buf.write(utf8Bom);
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        if (c > 0) buf.write(',');
        final protect = r > 0 && !rawNumericColumns.contains(c);
        buf.write(escapeCell(row[c], protectFormula: protect));
      }
      buf.write('\r\n');
    }
    return buf.toString();
  }

  /// Strictly decodes RFC 4180 CSV handling UTF-8 BOM, CRLF/LF, quotes,
  /// escaped quotes (""), embedded commas, and embedded newlines.
  static List<List<String>> decode(String input) {
    var text = input;
    if (text.startsWith(utf8Bom)) {
      text = text.substring(1);
    }
    if (text.isEmpty) return const [];

    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    var i = 0;

    while (i < text.length) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i += 2;
          } else {
            inQuotes = false;
            i++;
          }
        } else {
          field.write(ch);
          i++;
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
          i++;
        } else if (ch == ',') {
          row.add(field.toString());
          field.clear();
          i++;
        } else if (ch == '\r') {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
          if (i + 1 < text.length && text[i + 1] == '\n') {
            i += 2;
          } else {
            i++;
          }
        } else if (ch == '\n') {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
          i++;
        } else {
          field.write(ch);
          i++;
        }
      }
    }

    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }

    // Drop trailing completely empty lines.
    while (rows.isNotEmpty &&
        rows.last.length == 1 &&
        rows.last.first.isEmpty) {
      rows.removeLast();
    }
    return rows;
  }

  /// Strips a single leading apostrophe inserted for formula protection if present.
  static String unescapeFormulaPrefix(String value) {
    if (value.length >= 2 && value[0] == "'") {
      final next = value[1];
      if (next == '=' || next == '+' || next == '-' || next == '@') {
        return value.substring(1);
      }
    }
    return value;
  }
}
