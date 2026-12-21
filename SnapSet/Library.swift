import Foundation
import Observation
import SwiftUI

struct Catalog: Codable {
    var presets = Self.initialOrder
    static let initialOrder = [1, 2, 3, 4, 7, 0, 8, 9, 10, 11, 12, 13, 5, 6].map { Preset.defaults[$0] }
    var favorites: Set<String> = []
    var recent: [String] = []

    mutating func record(_ id: String) {
        recent = [id] + recent.filter { $0 != id }.prefix(4)
    }

    mutating func remove(_ id: String) {
        presets.removeAll { $0.id == id }
        favorites.remove(id)
        recent.removeAll { $0 == id }
    }

    mutating func restore() {
        presets = presets.filter { !$0.isDefault } + Self.initialOrder
    }
}

@MainActor @Observable
final class Library {
    private(set) var catalog: Catalog
    var warning: String?
    private let file: URL
    private var writable = true

    init(file: URL = URL.applicationSupportDirectory.appending(path: "presets-v1.json")) {
        self.file = file
        catalog = Catalog()
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: file))
        } catch {
            writable = false
            warning = "저장된 프리셋을 읽지 못해 기본 목록을 표시합니다. 원본 보호를 위해 저장을 중단했습니다."
        }
    }

    @discardableResult
    func change(_ edit: (inout Catalog) -> Void) -> Bool {
        guard writable else {
            warning = "파일을 읽을 수 없어 변경 내용을 저장하지 못했습니다."
            return false
        }
        var next = catalog
        edit(&next)
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(next).write(to: file, options: .atomic)
            catalog = next
            return true
        } catch {
            warning = "기기에 저장할 수 없습니다. 저장 공간을 확인하세요."
            return false
        }
    }

    func upsert(_ preset: Preset) -> Bool {
        change {
            if let i = $0.presets.firstIndex(where: { $0.id == preset.id }) {
                $0.presets[i] = preset
            } else {
                $0.presets.insert(preset, at: 0)
            }
        }
    }

    func toggle(_ id: String) {
        change {
            if !$0.favorites.insert(id).inserted { $0.favorites.remove(id) }
        }
    }
}
