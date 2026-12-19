String menuPrice(Object? value) {
  final n = (value ?? '').toString().replaceAll('₽', '').trim();
  return n.isEmpty ? '' : '$n ₽';
}
