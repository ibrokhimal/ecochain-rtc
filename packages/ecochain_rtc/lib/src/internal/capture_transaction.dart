/// Opens and attaches a replacement before committing its public state.
/// Ownership transfers to the caller only on success; stale or failed captures
/// are released. A current failed attachment is rolled back to the old source.
Future<T?> replaceCapture<T>({
  required Future<T> Function() capture,
  required bool Function() isCurrent,
  required Future<void> Function(T) attach,
  required Future<void> Function() commit,
  required Future<void> Function() rollback,
  required Future<void> Function(T) release,
}) async {
  final resource=await capture();
  var transferred=false;
  var attached=false;
  try {
    if(!isCurrent()) return null;
    attached=true;
    await attach(resource);
    if(!isCurrent()) return null;
    await commit();
    if(!isCurrent()) return null;
    transferred=true;
    return resource;
  } catch (_) {
    if(attached&&isCurrent()) await rollback();
    rethrow;
  } finally {
    if(!transferred) await release(resource);
  }
}
