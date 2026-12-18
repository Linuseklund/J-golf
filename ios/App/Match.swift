import Foundation

struct Player: Codable, Equatable {
    var name: String
    var scores: [Int]
    var n: Int
    var valid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        name.utf8.count <= 42 && scores.count <= 18 &&
        (0...999).contains(n) && scores.allSatisfy { (1...999).contains($0) }
    }
}

// One GATT value holds four 82-byte player records plus the match header.
enum GolfWire {
    static func pack(_ player: Player) -> Data {
        guard player.valid else { return Data() }
        var result = Data([UInt8(player.name.utf8.count)])
        result.append(contentsOf: player.name.utf8)
        result.append(UInt8(player.scores.count))
        for value in [player.n] + player.scores {
            result.append(UInt8(value >> 8))
            result.append(UInt8(value & 255))
        }
        return result
    }
    static func unpack(_ bytes: Data) -> Player? {
        let b = Array(bytes)
        guard let size = b.first, size > 0, size <= 42 else { return nil }
        let i = Int(size) + 1
        guard b.count >= i+3, let name = String(bytes:b[1..<i],encoding:.utf8),
              b[i] <= 18, b.count == i+3+2*Int(b[i]) else {return nil}
        func number(_ j: Int) -> Int { Int(b[j])*256 + Int(b[j+1]) }
        let scores = stride(from:i+3,to:b.count,by:2).map(number)
        let player = Player(name:name,scores:scores,n:number(i+1))
        return player.valid ? player : nil
    }
    static func match(_ players:[Player], started:Bool) -> Data {
        var data = Data([1,started ? 1 : 0])
        for p in players {
            let item = pack(p)
            data.append(UInt8(item.count))
            data.append(item)
        }
        return data
    }
    static func parse(_ data:Data) -> ([Player],Bool)? {
        let b = Array(data)
        guard b.count >= 3, b[0] == 1, b[1] < 2 else {return nil}
        var list:[Player] = []
        var i = 2
        while i < b.count {
            let end = i+1+Int(b[i])
            guard end <= b.count, list.count < 4,
                  let player = unpack(Data(b[(i+1)..<end])) else {return nil}
            list.append(player)
            i = end
        }
        return (list,b[1] == 1)
    }
}
