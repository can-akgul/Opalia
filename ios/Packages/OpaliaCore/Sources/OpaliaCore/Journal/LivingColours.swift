import Foundation

/// Bir iksirin kürede görünen yüzü.
public struct PotionFace: Hashable, Sendable {
    public let name: String
    public let color: HexColor
}

extension PotionShelf {
    /// Gizlenen iksirler de içindedir; geçmiş kürelerde görünmeye devam ederler.
    public func faces(name: (Potion) -> String = { $0.customName ?? "" }) -> [String: PotionFace] {
        Dictionary(potions.map { ($0.id, PotionFace(name: name($0), color: $0.color)) }, uniquingKeysWith: { $1 })
    }
}

extension OrbLook {
    /// Küre iksirlerine bağlıdır: adı ve rengi raftaki güncel iksirden alır. Desen ve oranlar değişmez.
    /// Aynı iksirin eski ve yeni rengi bir küredeyse tek renk olur. Rafta olmayan renkler (partner) olduğu gibi kalır.
    public func following(_ faces: [String: PotionFace]) -> OrbLook {
        var look = self
        look.mix = []
        for var share in mix {
            guard let face = faces[share.potionID] else {
                look.mix.append(share)
                continue
            }
            if let index = look.mix.firstIndex(where: { $0.potionID == share.potionID }) {
                look.mix[index].ratio += share.ratio
            } else {
                share.name = face.name
                share.color = face.color
                look.mix.append(share)
            }
        }
        return look
    }
}

extension Journal {
    public mutating func follow(_ faces: [String: PotionFace]) {
        self = Journal(records: days.values.map {
            var record = $0
            record.look = record.look.following(faces)
            return record
        })
    }
}
