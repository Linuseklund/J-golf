import Foundation
let players = (1...4).map { i in
    Player(name:String(repeating:"界",count:13) + String(i),scores:Array(repeating:999,count:18),n:999)
}
let packet = GolfWire.match(players,started:true)
precondition(packet.count <= 512)
let decoded = GolfWire.parse(packet)!
precondition(decoded.0 == players && decoded.1)
precondition(GolfWire.parse(Data(packet.dropLast())) == nil)
precondition(GolfWire.parse(GolfWire.match(players + [players[0]],started:false)) == nil)
for i in 0...18 {
    let p = Player(name:"Ängsö",scores:Array(repeating:4,count:i),n:2)
    precondition(GolfWire.unpack(GolfWire.pack(p)) == p)
}
print("Bluetooth round-trip passed for 4 players, 18 holes and",packet.count,"bytes")
