import CryptoKit
import Foundation
import SwiftData

@Model
class HistoryItemContent {
  static let externalStorageThreshold = 512 * 1024

  var type: String = ""
  var value: Data?
  var valueFileName: String?

  // External files are immutable until setValue replaces them. Keep only metadata in memory.
  @Transient private var storedSize: Int?
  @Transient private var storedDigest: SHA256.Digest?

  private var byteCount: Int? {
    if let value { return value.count }
    if let storedSize { return storedSize }
    guard let externalValueURL else { return nil }
    storedSize = try? externalValueURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
    return storedSize
  }

  func matches(_ other: HistoryItemContent) -> Bool {
    guard type == other.type else { return false }
    if valueFileName == nil && other.valueFileName == nil { return value == other.value }
    guard byteCount == other.byteCount else { return false }
    // Read each uncached candidate once. A digest match still needs exact equality.
    var lhs: Data?
    var rhs: Data?
    if valueFileName != nil && other.valueFileName != nil {
      if storedDigest == nil {
        lhs = resolvedValue
        storedDigest = lhs.map { SHA256.hash(data: $0) }
      }
      if other.storedDigest == nil {
        rhs = other.resolvedValue
        other.storedDigest = rhs.map { SHA256.hash(data: $0) }
      }
      guard storedDigest == other.storedDigest else { return false }
    }
    return (lhs ?? resolvedValue) == (rhs ?? other.resolvedValue)
  }

  @Relationship
  var item: HistoryItem?

  var resolvedValue: Data? {
    if let value {
      return value
    }

    guard let externalValueURL else {
      return nil
    }

    return try? Data(contentsOf: externalValueURL, options: .uncached)
  }

  var resolvedValueFileURL: URL? { externalValueURL }

  var hasStoredValueFile: Bool {
    guard let externalValueURL else {
      return false
    }

    return FileManager.default.fileExists(atPath: externalValueURL.path)
  }

  init(type: String, value: Data? = nil) {
    self.type = type
    setValue(value)
  }

  func setValue(_ data: Data?) {
    deleteStoredValueFile()

    guard let data else {
      value = nil
      valueFileName = nil
      return
    }

    guard data.count > Self.externalStorageThreshold else {
      value = data
      valueFileName = nil
      return
    }

    do {
      let fileName = UUID().uuidString
      let fileURL = Self.externalStorageDirectory.appending(path: fileName)
      try FileManager.default.createDirectory(at: Self.externalStorageDirectory, withIntermediateDirectories: true)
      try data.write(to: fileURL, options: .atomic)
      value = nil
      valueFileName = fileName
      storedSize = data.count
    } catch {
      value = data
      valueFileName = nil
    }
  }

  func deleteStoredValueFile() {
    storedSize = nil
    storedDigest = nil
    guard let externalValueURL else {
      valueFileName = nil
      return
    }

    try? FileManager.default.removeItem(at: externalValueURL)
    valueFileName = nil
  }

  private static let externalStorageDirectory = URL.applicationSupportDirectory
    .appending(path: "Maccy/Contents", directoryHint: .isDirectory)

  private var externalValueURL: URL? {
    guard let valueFileName else {
      return nil
    }

    return Self.externalStorageDirectory.appending(path: valueFileName)
  }
}
