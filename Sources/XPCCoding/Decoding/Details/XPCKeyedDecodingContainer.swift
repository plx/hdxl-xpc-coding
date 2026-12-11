// Derived from CodableXPC; substantially modified by hdxl-xpc-coding contributors.
// Licensed under Apache License v2.0 with Runtime Library Exception.
// See LICENSE and THIRD_PARTY_NOTICES.md for details.

import Foundation
import XPC

// MARK: XPCKeyedDecodingContainer

/// Internal keyed-decoding container.
internal final class XPCKeyedDecodingContainer<Key: CodingKey>: KeyedDecodingContainerProtocol {

  internal typealias StringKeyStrategy = XPCDecoder.StringKeyStrategy

  internal typealias StringValueStrategy = XPCDecoder.StringValueStrategy

  /// We always read the string key strategy from the decoder.
  internal var stringKeyStrategy: XPCDecoder.StringKeyStrategy { decoder.stringKeyStrategy }

  /// We always read the string value strategy from the decoder.
  internal var stringValueStrategy: XPCDecoder.StringValueStrategy { decoder.stringValueStrategy }

  // MARK: - Properties

  /// A reference to the decoder we're reading from.
  internal let decoder: _XPCDecoder

  /// The path of coding keys taken to get to this point in decoding.
  internal var codingPath: [CodingKey]

  /// The underlying XPC dictionary from which we're decoding.
  internal let underlyingXPCDictionary: xpc_object_t

  /// Strictly-decoded key strings, cached before this container is exposed.
  internal let validatedKeyStrings: [String]

  private var valuesForIndex: [xpc_object_t]?
  private var valuesByKeyBytes: [Data: xpc_object_t]?

  /// The recursive decoding depth of this dictionary below the root object.
  internal let depth: Int

  // MARK: - Initialization

  /// Initializes `self` by referencing the given decoder and container.
  ///
  /// - Parameters:
  ///   - decoder: The decoder to reference.
  ///   - underlyingXPCDictionary: The underlying XPC dictionary to wrap.
  ///   - codingPath: The path of coding keys taken to get to this point in decoding.
  ///   - depth: The recursive decoding depth of this container.
  /// - Throws: `DecodingError.valueNotFound` for XPC null, or
  ///   `DecodingError.typeMismatch` if the underlying XPC object is not a dictionary.
  internal init(
    referencing decoder: _XPCDecoder,
    wrapping underlyingXPCDictionary: xpc_object_t,
    codingPath: [any CodingKey],
    depth: Int? = nil
  ) throws {
    let xpcObjectType = xpc_get_type(underlyingXPCDictionary)
    guard xpcObjectType == XPC_TYPE_DICTIONARY else {
      if xpcObjectType == XPC_TYPE_NULL {
        throw DecodingError.valueNotFound(
          [String: Any].self,
          DecodingError.Context(
            codingPath: codingPath,
            debugDescription: "Expected an XPC dictionary, but found XPC null."
          )
        )
      }
      throw DecodingError.typeMismatch(
        [String: Any].self,
        DecodingError.Context(
          codingPath: codingPath,
          debugDescription:
            """
            Expected an XPC dictionary for a keyed decoding container, but found \
            \(xpcObjectType.typeDescription).
            """
        )
      )
    }

    let depth = depth ?? decoder.depth
    let validated = try decoder.decodingState.validateDictionary(
      underlyingXPCDictionary,
      stringKeyStrategy: decoder.stringKeyStrategy,
      codingPath: codingPath
    )

    self.decoder = decoder
    self.underlyingXPCDictionary = underlyingXPCDictionary
    self.validatedKeyStrings = validated.keys
    self.valuesForIndex = validated.valuesForIndex
    self.codingPath = codingPath
    self.depth = depth
  }

  // MARK: - KeyedDecodingContainerProtocol

  /// The strictly-decoded keys representable by this container's `CodingKey`.
  ///
  /// `CodingKey` construction is deferred because synthesized `Decodable`
  /// implementations generally request known keys directly without reading
  /// `allKeys`.
  internal var allKeys: [Key] {
    if let valuesForIndex {
      // XPC distinguishes canonically equivalent UTF-8 spellings. The strict
      // percent transform is reversible, so decoded bytes also identify a key.
      var index = [Data: xpc_object_t](minimumCapacity: valuesForIndex.count)
      for (key, value) in zip(validatedKeyStrings, valuesForIndex) {
        index[Data(key.utf8)] = value
      }
      self.valuesByKeyBytes = index
      self.valuesForIndex = nil
    }
    return validatedKeyStrings.compactMap {
      Key(stringValue: $0)
    }
  }

  internal func contains(_ key: Key) -> Bool {
    possibleXPCObject(for: key) != nil
  }

  internal func decodeNil(forKey key: Key) throws -> Bool {
    let value = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      try decoder.prepareToVisitChild(
        at: codingPath,
        depth: depth + 1
      )
      return value.isNull
    }
  }

  internal func decode(_ type: Bool.Type, forKey key: Key) throws -> Bool {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int.Type, forKey key: Key) throws -> Int {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int8.Type, forKey key: Key) throws -> Int8 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int16.Type, forKey key: Key) throws -> Int16 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int32.Type, forKey key: Key) throws -> Int32 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int64.Type, forKey key: Key) throws -> Int64 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Int128.Type, forKey key: Key) throws -> Int128 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt.Type, forKey key: Key) throws -> UInt {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt8.Type, forKey key: Key) throws -> UInt8 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt16.Type, forKey key: Key) throws -> UInt16 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt32.Type, forKey key: Key) throws -> UInt32 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt64.Type, forKey key: Key) throws -> UInt64 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: UInt128.Type, forKey key: Key) throws -> UInt128 {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Float.Type, forKey key: Key) throws -> Float {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: Double.Type, forKey key: Key) throws -> Double {
    try extractValue(ofType: type, forKey: key)
  }

  internal func decode(_ type: String.Type, forKey key: Key) throws -> String {
    try extractString(forKey: key)
  }

  internal func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      try decoder.decodeChildValue(
        type,
        from: xpcObject,
        at: codingPath,
        depth: depth + 1
      )
    }
  }

  internal func nestedContainer<NestedKey>(
    keyedBy type: NestedKey.Type,
    forKey key: Key
  ) throws -> KeyedDecodingContainer<NestedKey> {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      let childDepth = depth + 1
      try decoder.prepareToVisitChild(
        at: codingPath,
        depth: childDepth
      )

      let container = try XPCKeyedDecodingContainer<NestedKey>(
        referencing: decoder,
        wrapping: xpcObject,
        codingPath: codingPath,
        depth: childDepth
      )

      return KeyedDecodingContainer<NestedKey>(container)
    }
  }

  internal func nestedUnkeyedContainer(forKey key: Key) throws -> UnkeyedDecodingContainer {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      let childDepth = depth + 1
      try decoder.prepareToVisitChild(
        at: codingPath,
        depth: childDepth
      )
      return try XPCUnkeyedDecodingContainer(
        referencing: decoder,
        wrapping: xpcObject,
        codingPath: codingPath,
        depth: childDepth
      )
    }
  }

  internal func superDecoder() throws -> Decoder {
    let xpcObject = try requiredXPCObject(for: XPCCodingKey.superKey)
    return try withTransientCodingKey(XPCCodingKey.superKey) { codingPath in
      let childDepth = depth + 1
      try decoder.prepareToVisitChild(
        at: codingPath,
        depth: childDepth
      )
      return _XPCDecoder(
        stringKeyStrategy: stringKeyStrategy,
        stringValueStrategy: stringValueStrategy,
        decoding: xpcObject,
        at: codingPath,
        userInfo: decoder.userInfo,
        decodingState: decoder.decodingState,
        depth: childDepth
      )
    }
  }

  internal func superDecoder(forKey key: Key) throws -> Decoder {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      let childDepth = depth + 1
      try decoder.prepareToVisitChild(
        at: codingPath,
        depth: childDepth
      )
      return _XPCDecoder(
        stringKeyStrategy: stringKeyStrategy,
        stringValueStrategy: stringValueStrategy,
        decoding: xpcObject,
        at: codingPath,
        userInfo: decoder.userInfo,
        decodingState: decoder.decodingState,
        depth: childDepth
      )
    }
  }
}

// MARK: - Support API

extension XPCKeyedDecodingContainer {

  /// Locates the XPC object for `key`, returning `nil` when absent.
  internal func possibleXPCObject(for key: CodingKey) -> xpc_object_t? {
    if let valuesByKeyBytes {
      switch stringKeyStrategy {
      case .passthrough:
        // Preserve C-string lookup's truncation at the first embedded NUL.
        return key.stringValue.withCString {
          valuesByKeyBytes[Data(bytes: $0, count: strlen($0))]
        }
      case .percentEscape:
        return valuesByKeyBytes[Data(key.stringValue.utf8)]
      }
    }
    return key.withUTF8CString(stringKeyStrategy: stringKeyStrategy) { keyCString in
      xpc_dictionary_get_value(underlyingXPCDictionary, keyCString)
    }
  }

  /// Locates the XPC object for the given `key`; throws an error when not found.
  internal func requiredXPCObject(for key: CodingKey) throws -> xpc_object_t {
    let possibleValue = possibleXPCObject(for: key)
    guard let value = possibleValue else {
      throw DecodingError.keyNotFound(
        key,
        DecodingError.Context(
          codingPath: codingPath,
          debugDescription: "No value found for key \(key.stringValue)"
        )
      )
    }

    return value
  }

  /// Performs `closure` with `key` added to the coding path, then removes it.
  internal func withTransientCodingKey<R>(
    _ key: Key,
    _ closure: ([any CodingKey]) throws -> R
  ) throws -> R {
    codingPath.append(key)
    defer {
      #if DEBUG
        let poppedKey = codingPath.removeLast()
        assert(poppedKey.stringValue == key.stringValue)
        assert(poppedKey.intValue == key.intValue)
      #else
        _ = codingPath.removeLast()
      #endif
    }
    return try closure(codingPath)
  }

  /// Special-case transient-coding-key helper for `XPCCodingKey`.
  ///
  /// - Note: used for encoding superclasses (etc.).
  internal func withTransientCodingKey<R>(
    _ key: XPCCodingKey,
    _ closure: ([any CodingKey]) throws -> R
  ) throws -> R {
    codingPath.append(key)
    defer {
      #if DEBUG
        let poppedKey = codingPath.removeLast()
        assert(poppedKey.stringValue == key.stringValue)
        assert(poppedKey.intValue == key.intValue)
      #else
        _ = codingPath.removeLast()
      #endif
    }
    return try closure(codingPath)
  }

  /// General-purpose extraction for a value of a specific type.
  internal func extractValue<Value>(
    ofType valueType: Value.Type,
    forKey key: Key
  ) throws -> Value where Value: XPCObjectExtractable {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      try decoder.extractChildValue(
        valueType,
        from: xpcObject,
        at: codingPath,
        depth: depth + 1
      )
    }
  }

  /// Special-case extraction for `String`, respecting our string key and value strategies.
  internal func extractString(
    forKey key: Key
  ) throws -> String {
    let xpcObject = try requiredXPCObject(for: key)
    return try withTransientCodingKey(key) { codingPath in
      try decoder.extractChildString(
        from: xpcObject,
        at: codingPath,
        depth: depth + 1
      )
    }
  }

}
