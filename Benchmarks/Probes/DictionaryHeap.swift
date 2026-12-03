// Compile against each release build as described in DictionaryScaling.md.
import Darwin
import XPCCoding
import XPC

private func liveBytes() -> Int {
  var stats = malloc_statistics_t()
  malloc_zone_statistics(nil, &stats)
  return stats.size_in_use
}

private struct HeapProbe: Decodable {
  // Exposing just one key keeps the returned allKeys array small at every size.
  enum Keys: String, CodingKey { case key0 }

  let afterContainer: Int
  let afterAllKeys: Int

  init(from decoder: any Decoder) throws {
    let before = liveBytes()
    let container = try decoder.container(keyedBy: Keys.self)
    afterContainer = liveBytes() - before
    let keys = container.allKeys
    afterAllKeys = withExtendedLifetime((container, keys)) { liveBytes() - before }
  }
}

for count in [8, 1_024, 16_384, 65_536] {
  let codec = XPCCodec()
  let input = try codec.encode(Dictionary(uniqueKeysWithValues: (0..<count).map { ("key\($0)", $0) }))
  _ = try codec.decode(HeapProbe.self, from: input)
  for _ in 0..<3 {
    let probe = try codec.decode(HeapProbe.self, from: input)
    print("\(count),\(probe.afterContainer),\(probe.afterAllKeys)")
  }
}
