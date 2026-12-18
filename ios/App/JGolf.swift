import SwiftUI
import WebKit
import CoreBluetooth

@main struct GolfApp: App {
    var body: some Scene {
        WindowGroup { Game().ignoresSafeArea(.container) }
    }
}
struct Game: UIViewRepresentable {
    func makeCoordinator() -> Link { Link() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "golf")
        let view = WKWebView(frame: .zero, configuration: config)
        context.coordinator.view = view
        view.scrollView.contentInsetAdjustmentBehavior = .never
        let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web")!
        view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
struct Player: Codable {
    let name: String
    let scores: [Int]
    let n: Int
}
final class Link: NSObject, WKScriptMessageHandler, CBPeripheralManagerDelegate, CBCentralManagerDelegate, CBPeripheralDelegate {
    weak var view: WKWebView?
    var host: CBPeripheralManager?
    var client: CBCentralManager?
    var server: CBPeripheral?
    var channel: CBCharacteristic?
    var service = CBUUID(string: "8FD51482-E053-4B57-AD19-C18C46365E12")
    let dataID = CBUUID(string: "ADB97032-92C5-4A95-A319-139A16301DA6")
    var me = Player(name:"", scores:[], n:0)
    var peers: [UUID:Player] = [:]
    var seen: [UUID:Date] = [:]
    var timer: Timer?
    var roster: [Player] { [me] + peers.keys.sorted { $0.uuidString < $1.uuidString }.compactMap { peers[$0] } }
    func send(_ players:[Player]) {
        guard let data = try? JSONEncoder().encode(players), let json = String(data:data,encoding:.utf8) else {return}
        view?.evaluateJavaScript("window.teamUpdate("+json+")")
    }
    func status(_ text:String) {
        view?.callAsyncJavaScript("window.bleError(message)",arguments:["message":text],in:nil,in:.page,completionHandler:nil)
    }
    func stop() {
        timer?.invalidate()
        host?.stopAdvertising()
        host?.removeAllServices()
        client?.stopScan()
        if let s = server { client?.cancelPeripheralConnection(s) }
        client = nil; server = nil; channel = nil; host = nil
        peers.removeAll(); seen.removeAll()
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let d = message.body as? [String:Any], let op = d["action"] as? String else {return}
        if op == "update" {
            guard let name = d["name"] as? String, let scores = d["scores"] as? [Int], let n = d["n"] as? Int else {return}
            me = Player(name:name,scores:scores,n:n)
            tick()
            return
        }
        stop()
        guard let code = d["code"] as? String, code.utf8.count == 6 else {return}
        let suffix = code.utf8.map { String(format:"%02X",$0) }.joined()
        service = CBUUID(string:"8FD51482-E053-4B57-AD19-"+suffix)
        if op == "host" {host = CBPeripheralManager(delegate:self, queue:nil)}
        else if op == "guest" {client = CBCentralManager(delegate:self, queue:nil)}
        timer = Timer.scheduledTimer(withTimeInterval:2,repeats:true) { [weak self] _ in self?.tick() }
    }
    func tick() {
        if host?.state == .poweredOn {
            for id in Array(peers.keys) where Date().timeIntervalSince(seen[id] ?? .distantPast) > 60 && peers[id]?.scores.count != 18 {peers[id] = nil}
            send(roster)
        } else if let s = server, let c = channel, s.state == .connected, let data = try? JSONEncoder().encode(me) {
            s.writeValue(data,for:c,type:.withResponse)
        }
    }
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral.state == .poweredOn else {status("Aktivera Bluetooth och tillåt åtkomst");return}
        let svc = CBMutableService(type:service,primary:true)
        svc.characteristics = [CBMutableCharacteristic(type:dataID,properties:[.read,.write],value:nil,permissions:[.readable,.writeable])]
        peripheral.add(svc)
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd added: CBService, error: Error?) {
        guard error == nil else {status("Kunde inte starta rummet");return}
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey:[service]])
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        guard let req = requests.first else {return}
        let key = req.central.identifier
        guard peers[key] != nil || peers.count < 3 else {peripheral.respond(to:req,withResult:.insufficientResources);return}
        guard let data = req.value, let p = try? JSONDecoder().decode(Player.self,from:data), p.name.utf8.count <= 42, p.scores.count <= 18, (0...999).contains(p.n), p.scores.allSatisfy({ (1...999).contains($0) }) else {peripheral.respond(to:req,withResult:.invalidAttributeValueLength);return}
        peers[key] = p; seen[key] = Date()
        peripheral.respond(to:req,withResult:.success)
        send(roster)
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        guard peers[request.central.identifier] != nil, let data = try? JSONEncoder().encode(roster), request.offset <= data.count else {peripheral.respond(to:request,withResult:.invalidOffset);return}
        request.value = data.subdata(in:request.offset..<data.count)
        peripheral.respond(to:request,withResult:.success)
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {status("Söker efter värden…");central.scanForPeripherals(withServices:[service])}
        else {status("Aktivera Bluetooth och tillåt åtkomst")}
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String:Any], rssi RSSI: NSNumber) {
        guard server == nil else {return}
        central.stopScan(); server = peripheral; peripheral.delegate = self; central.connect(peripheral)
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {peripheral.discoverServices([service])}
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard central === client else {return}
        server = nil; channel = nil; centralManagerDidUpdateState(central)
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        centralManager(central,didDisconnectPeripheral:peripheral,error:error)
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let svc = peripheral.services?.first(where:{$0.uuid == service}) {peripheral.discoverCharacteristics([dataID],for:svc)}
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        channel = service.characteristics?.first(where:{$0.uuid == dataID}); tick()
    }
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil else {status("Rummet är fullt eller anslutningen bröts");return}
        peripheral.readValue(for:characteristic)
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let data = characteristic.value, let list = try? JSONDecoder().decode([Player].self,from:data) {send(list)}
    }
}
