import Darwin
import Foundation
import XPCCoding
import XPC

enum DictionaryScaling {
  static func scenarios(count: Int, shape: String) throws -> [BenchmarkScenario] {
    guard count <= 65_536 else {
      throw CLIError("Dictionary size exceeds the standard decoder limit of 65,536.")
    }
    let keys = try makeKeys(count: count, shape: shape)
    let entries = Dictionary(uniqueKeysWithValues: keys.enumerated().map { ($0.element, $0.offset) })
    let raw = RawDictionaryInputs(keys: keys, reversed: shape == "reversed")
    let rawDictionary = raw.bulk()
    let name = "dictionary/\(shape)/\(count)"

    func scenario(_ operation: String, body: @escaping () throws -> UInt64) -> BenchmarkScenario {
      BenchmarkScenario(
        name: "\(name)/\(operation)",
        category: "dictionary",
        operation: operation,
        logicalByteCount: nil,
        encodedXPCObjectCount: count + 1,
        maximumIterationsPerSample: 10_000,
        includedInSmokeRun: false,
        body: body
      )
    }

    var scenarios = [
      scenario("raw/insert") {
        let dictionary = xpc_dictionary_create_empty()
        for index in raw.keys.indices {
          xpc_dictionary_set_value(dictionary, raw.keys[index], raw.values[index])
        }
        return UInt64(xpc_dictionary_get_count(dictionary))
      },
      scenario("raw/bulk") {
        UInt64(xpc_dictionary_get_count(raw.bulk()))
      },
      scenario("raw/lookup") {
        var sum: Int64 = 0
        for key in raw.lookupKeys {
          sum += xpc_dictionary_get_int64(rawDictionary, key)
        }
        return UInt64(sum)
      },
      scenario("raw/enumerate") {
        var sum: Int64 = 0
        xpc_dictionary_apply(rawDictionary) { _, value in
          sum += xpc_int64_get_value(value)
          return true
        }
        return UInt64(sum)
      },
    ]
    let encoded = try XPCCodec().encode(entries)
    for strategy in XPCCodec.StringKeyStrategy.allCases {
      let codec = XPCCodec(configuration: .init(stringKeyStrategy: strategy, stringValueStrategy: .standard))
      let prefix = strategy == .percentEscape ? "percent-escape" : "passthrough"
      scenarios.append(
        scenario("\(prefix)/encode") {
          UInt64(xpc_dictionary_get_count(try codec.encode(entries)))
        })
      scenarios.append(
        scenario("\(prefix)/decode") {
          UInt64(try codec.decode([String: Int].self, from: encoded).values.reduce(0, +))
        })
      scenarios.append(
        scenario("\(prefix)/one-key") {
          UInt64(try codec.decode(OneKey.self, from: encoded).key0)
        })
    }
    return scenarios
  }

  private static func makeKeys(count: Int, shape: String) throws -> [String] {
    switch shape {
    case "sequential", "reversed":
      return (0..<count).map { "key\($0)" }
    case "random", "prefix":
      let prefix = shape == "prefix" ? String(repeating: "p", count: 96) : ""
      // A permutation of the input integers gives deterministic, distinct hex keys.
      return (0..<count).map { index in
        // Keep one known field for the synthesized one-key decode.
        if index == 0 { return "key0" }
        let bits = UInt64(index) &* 0x9e37_79b9_7f4a_7c15
        return prefix + String(format: "%016llx", bits)
      }
    default:
      throw CLIError("Unknown dictionary shape: \(shape)")
    }
  }

  private struct OneKey: Decodable {
    let key0: Int
  }
}

private final class RawDictionaryInputs {
  let keys: [UnsafePointer<CChar>]
  let values: [xpc_object_t?]
  let lookupKeys: [UnsafePointer<CChar>]

  init(keys strings: [String], reversed: Bool) {
    lookupKeys = strings.map {
      guard let copy = strdup($0) else { preconditionFailure("Unable to allocate a fixture key") }
      return UnsafePointer(copy)
    }
    keys = reversed ? Array(lookupKeys.reversed()) : lookupKeys
    let indices = Array(strings.indices)
    values = (reversed ? Array(indices.reversed()) : indices).map { xpc_int64_create(Int64($0)) }
  }

  deinit {
    for key in lookupKeys {
      free(UnsafeMutablePointer(mutating: key))
    }
  }

  func bulk() -> xpc_object_t {
    xpc_dictionary_create(keys, values, keys.count)
  }
}
