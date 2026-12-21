import Foundation

/// 1.56 (his ask): several photos per expense, kept apart — receipts (proof of the price) and
/// keepsakes (photos to remember it by: what was bought, the place, the people).
///
/// How it is stored, so expenses from before 1.56 need no change: the FIRST receipt stays in the
/// expense's old photo fields; every other photo is kept together in one extra field (`more`),
/// and the first keepsake's small copy in another (for the list rows).
public struct Shot: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID
    public var photo: Data
    public var thumb: Data?

    public init(id: UUID = UUID(), photo: Data, thumb: Data?) {
        self.id = id
        self.photo = photo
        self.thumb = thumb
    }
}

public enum ShotKind: String, Codable, Sendable, CaseIterable {
    case receipt, keepsake
}

public struct PhotoSet: Codable, Equatable, Sendable {
    public var receipts: [Shot] = []
    public var keepsakes: [Shot] = []

    public init(receipts: [Shot] = [], keepsakes: [Shot] = []) {
        self.receipts = receipts
        self.keepsakes = keepsakes
    }

    public var isEmpty: Bool { receipts.isEmpty && keepsakes.isEmpty }
    public var count: Int { receipts.count + keepsakes.count }

    public subscript(kind: ShotKind) -> [Shot] {
        get { kind == .receipt ? receipts : keepsakes }
        set { if kind == .receipt { receipts = newValue } else { keepsakes = newValue } }
    }

    /// The set as an expense keeps it: old photo fields + the extra field.
    public init(first: Data?, firstThumb: Data?, more: Data?) {
        if let more, let rest = try? JSONDecoder().decode(PhotoSet.self, from: more) {
            self = rest
        }
        if let first { receipts.insert(Shot(photo: first, thumb: firstThumb), at: 0) }
    }

    /// What goes back into the expense's fields.
    public var stored: (first: Data?, firstThumb: Data?, more: Data?, keepsakeThumb: Data?) {
        let first = receipts.first
        let rest = PhotoSet(receipts: Array(receipts.dropFirst()), keepsakes: keepsakes)
        let more = rest.isEmpty ? nil : try? JSONEncoder().encode(rest)
        return (first?.photo, first?.thumb, more, keepsakes.first?.thumb)
    }

    public mutating func add(_ shot: Shot, as kind: ShotKind) { self[kind].append(shot) }

    public mutating func remove(_ id: UUID) {
        receipts.removeAll { $0.id == id }
        keepsakes.removeAll { $0.id == id }
    }

    /// Moves a photo to the other row (at its end).
    public mutating func move(_ id: UUID, to kind: ShotKind) {
        guard let shot = (receipts + keepsakes).first(where: { $0.id == id }) else { return }
        remove(id)
        self[kind].append(shot)
    }

    public func kind(of id: UUID) -> ShotKind? {
        if receipts.contains(where: { $0.id == id }) { return .receipt }
        if keepsakes.contains(where: { $0.id == id }) { return .keepsake }
        return nil
    }
}
