import Foundation

/// Adds the meeting sound and the microphone into one stereo track.
///
/// Both sources deliver chunks stamped with the host clock, at their own pace
/// and with gaps (nothing arrives while the microphone is off). Samples are
/// placed on one timeline by their time; a stretch is final once it is older
/// than `latency`, whether or not every source filled it.
final class AudioMixer {
  static let sampleRate = 48_000.0

  private let latency: Int
  /// Interleaved stereo not read yet; begins at frame `head`.
  private var samples: [Float] = []
  private var head = 0
  /// Where the next chunk of each source goes.
  private var cursors: [String: Int] = [:]

  init(latency: Double = 0.5) {
    self.latency = Int(latency * Self.sampleRate)
  }

  /// Adds `left`/`right` samples of `source`, captured `seconds` after the start.
  func add(_ source: String, at seconds: Double, left: [Float], right: [Float]) {
    guard seconds.isFinite, seconds < 7 * 24 * 3600 else { return }
    let count = min(left.count, right.count)
    var start = Int((seconds * Self.sampleRate).rounded())
    // Timestamps jitter by a few ms: follow the previous chunk without a click
    // unless the source really paused or drifted.
    if let next = cursors[source], abs(start - next) < Int(0.06 * Self.sampleRate) { start = next }
    cursors[source] = start + count
    let skip = max(0, head - start)
    guard skip < count else { return }
    let end = start + count - head
    if samples.count < end * 2 { samples.append(contentsOf: repeatElement(0, count: end * 2 - samples.count)) }
    for index in skip..<count {
      let at = (start + index - head) * 2
      samples[at] += left[index]
      samples[at + 1] += right[index]
    }
  }

  /// Takes everything final at `seconds`; silence where no source had sound.
  func read(until seconds: Double, flush: Bool = false) -> (frame: Int, samples: [Float])? {
    let end = Int(seconds * Self.sampleRate) - (flush ? 0 : latency)
    let count = end - head
    guard count > 0 else { return nil }
    var result = Array(samples.prefix(count * 2))
    samples.removeFirst(result.count)
    if result.count < count * 2 { result.append(contentsOf: repeatElement(0, count: count * 2 - result.count)) }
    for index in result.indices { result[index] = max(-1, min(1, result[index])) }
    let frame = head
    head = end
    return (frame, result)
  }
}
