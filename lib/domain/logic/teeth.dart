/// Tooth ids: adult `UR6` (arch U/L, side R/L, number 1-8); child `cUR5` (1-5).
class ToothId {
  final bool child;
  final String arch; // U | L
  final String side; // R | L
  final int n;
  const ToothId(this.child, this.arch, this.side, this.n);

  static ToothId parse(String id) {
    final child = id.startsWith('c');
    final s = child ? id.substring(1) : id;
    return ToothId(child, s[0], s[1], int.tryParse(s.substring(2)) ?? 1);
  }

  bool get upper => arch == 'U';
}

/// Teeth of one arch, ordered as drawn: patient right (8..1) then left (1..8).
List<String> archSequence({required bool child, required String arch}) {
  final max = child ? 5 : 8;
  final pre = child ? 'c' : '';
  return [
    for (var n = max; n >= 1; n--) '$pre${arch}R$n',
    for (var n = 1; n <= max; n++) '$pre${arch}L$n',
  ];
}

List<String> allTeeth({required bool child}) =>
    [...archSequence(child: child, arch: 'U'), ...archSequence(child: child, arch: 'L')];

/// Default canals created for a root-canal case on this tooth (Arabic list values).
List<String> canalTemplate(String id) {
  final p = ToothId.parse(id);
  final n = p.n;
  if (p.child) {
    if (n >= 4) return p.upper ? ['ميزيو بكال', 'ديستو بكال', 'بلاتال'] : ['ميزيال', 'ديستال'];
    return ['قناة واحدة'];
  }
  if (p.upper) {
    if (n >= 6) return ['ميزيو بكال', 'ديستو بكال', 'بلاتال'];
    if (n >= 4) return ['بكال', 'بلاتال'];
    return ['قناة واحدة'];
  }
  if (n >= 6) return ['ميزيو بكال', 'ميزيو لساني', 'ديستال'];
  return ['قناة واحدة'];
}
