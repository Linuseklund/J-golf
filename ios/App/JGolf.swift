import SwiftUI
import WebKit
import CoreBluetooth

@main struct GolfApp: App {
    var body: some Scene {
        WindowGroup { Game().ignoresSafeArea(.container) }
    }
}
struct Game: UIViewRepresentable {
    func makeCoordinator() -> GolfLink { GolfLink() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "golf")
        let view = WKWebView(frame: .zero, configuration: config)
        context.coordinator.view = view
        view.navigationDelegate = context.coordinator
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.bounces = false
        if let url = Bundle.main.url(forResource:"index",withExtension:"html") {
            view.loadFileURL(url, allowingReadAccessTo:url.deletingLastPathComponent())
        }
        return view
    }
    static func dismantleUIView(_ uiView: WKWebView, coordinator: GolfLink) {
        coordinator.stop()
        uiView.configuration.userContentController.removeScriptMessageHandler(forName:"golf")
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

final class GolfLink: NSObject, WKScriptMessageHandler, WKNavigationDelegate, CBPeripheralManagerDelegate, CBCentralManagerDelegate, CBPeripheralDelegate {
    weak var view: WKWebView?
    var host: CBPeripheralManager?
    var client: CBCentralManager?
    var server: CBPeripheral?
    var channel: CBCharacteristic?
    var service = CBUUID(string:"8FD51482-E053-4B57-AD19-C18C46365E12")
    let dataID = CBUUID(string:"ADB97032-92C5-4A95-A319-139A16301DA6")
    var me = Player(name:"",scores:[],n:0)
    var peers: [UUID:Player] = [:]
    var seen: [UUID:Date] = [:]
    var snapshots: [UUID:Data] = [:]
    var timer: Timer?
    var busy = false
    var started = false
    var lastActivity = Date()
    var roster: [Player] { [me] + peers.keys.sorted { $0.uuidString < $1.uuidString }.compactMap { peers[$0] } }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        stop()
        webView.reload()
    }
    func send(_ players:[Player]) {
        guard let data = try? JSONEncoder().encode(players), let json = String(data:data,encoding:.utf8) else {return}
        view?.callAsyncJavaScript("window.teamUpdate(JSON.parse(payload),running)",arguments:["payload":json,"running":started],in:nil,in:.page,completionHandler:nil)
    }
    func status(_ text:String) {
        view?.callAsyncJavaScript("window.bleError(message)",arguments:["message":text],in:nil,in:.page,completionHandler:nil)
    }
    func stop() {
        timer?.invalidate()
        timer = nil
        UIApplication.shared.isIdleTimerDisabled = false
        if host?.state == .poweredOn {
            host?.stopAdvertising()
            host?.removeAllServices()
        }
        if client?.state == .poweredOn {
            client?.stopScan()
            if let s = server { client?.cancelPeripheralConnection(s) }
        }
        server?.delegate = nil
        client = nil; server = nil; channel = nil; host = nil
        peers.removeAll(); seen.removeAll(); snapshots.removeAll()
        busy = false; started = false
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, view?.url?.isFileURL == true,
              let d = message.body as? [String:Any], let op = d["action"] as? String else {return}
        if op == "update" {
            guard let name = d["name"] as? String, let scores = d["scores"] as? [Int], let n = d["n"] as? Int else {return}
            let current = Player(name:name,scores:scores,n:n)
            guard current.valid else {return}
            me = current
            tick()
            return
        }
        if op == "begin" {
            guard host?.isAdvertising == true, !peers.isEmpty else {status("Vänta på en medspelare");return}
            started = true
            send(roster)
            return
        }
        stop()
        guard let code = d["code"] as? String, code.utf8.count == 6, op == "host" || op == "guest" else {return}
        me = Player(name:"",scores:[],n:0)
        UIApplication.shared.isIdleTimerDisabled = true
        lastActivity = Date()
        let suffix = code.utf8.map { String(format:"%02X",$0) }.joined()
        service = CBUUID(string:"8FD51482-E053-4B57-AD19-"+suffix)
        if op == "host" {host = CBPeripheralManager(delegate:self, queue:nil)}
        else {client = CBCentralManager(delegate:self, queue:nil)}
        timer = Timer.scheduledTimer(withTimeInterval:1.5,repeats:true) { [weak self] _ in self?.tick() }
    }
    func tick() {
        guard me.valid else {return}
        if host?.isAdvertising == true {
            for id in Array(peers.keys) where Date().timeIntervalSince(seen[id] ?? .distantPast) > 25 && peers[id]?.scores.count != 18 {
                peers[id] = nil; seen[id] = nil; snapshots[id] = nil
            }
            send(roster)
        } else if let central = client, central.state == .poweredOn {
            guard let s = server else {
                if Date().timeIntervalSince(lastActivity)>12 {status("Ingen värd hittad. Kontrollera koden och håll värdens app öppen.")}
                return
            }
            if Date().timeIntervalSince(lastActivity) > 12 {
                central.cancelPeripheralConnection(s)
                reconnect(central,s)
                return
            }
            guard !busy, let c = channel, s.state == .connected else {return}
            let item = GolfWire.pack(me)
            guard item.count <= s.maximumWriteValueLength(for:.withResponse) else {status("För stort meddelande för Bluetooth");return}
            busy = true
            s.writeValue(item,for:c,type:.withResponse)
        }
    }
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral === host else {return}
        guard peripheral.state == .poweredOn else {status("Aktivera Bluetooth och tillåt J.GOLF i Inställningar");return}
        peripheral.stopAdvertising()
        peripheral.removeAllServices()
        let svc = CBMutableService(type:service,primary:true)
        svc.characteristics = [CBMutableCharacteristic(type:dataID,properties:[.read,.write],value:nil,permissions:[.readable,.writeable])]
        peripheral.add(svc)
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd added: CBService, error: Error?) {
        guard peripheral === host else {return}
        guard error == nil else {status("Kunde inte starta rummet");return}
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey:[service]])
    }
    func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?) {
        guard peripheral === host else {return}
        if error != nil {status("Kunde inte öppna Bluetooth-rummet")} else {tick()}
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        guard let req = requests.first else {return}
        let key = req.central.identifier
        guard peripheral === host,requests.count == 1,req.offset == 0,req.characteristic.uuid == dataID,
              let data = req.value, let p = GolfWire.unpack(data) else {peripheral.respond(to:req,withResult:.invalidAttributeValueLength);return}
        guard peers[key] != nil || peers.count < 3 else {peripheral.respond(to:req,withResult:.insufficientResources);return}
        guard p.name.lowercased() != me.name.lowercased(),
              !peers.contains(where: { $0.key != key && $0.value.name.lowercased() == p.name.lowercased() })
        else {peripheral.respond(to:req,withResult:.writeNotPermitted);return}
        peers[key] = p; seen[key] = Date()
        peripheral.respond(to:req,withResult:.success)
        send(roster)
    }
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        let id = request.central.identifier
        guard peripheral === host, peers[id] != nil else {peripheral.respond(to:request,withResult:.readNotPermitted);return}
        if request.offset == 0 {snapshots[id] = GolfWire.match(roster,started:started)}
        guard let data = snapshots[id], request.offset <= data.count else {peripheral.respond(to:request,withResult:.invalidOffset);return}
        request.value = data.subdata(in:request.offset..<data.count)
        peripheral.respond(to:request,withResult:.success)
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === client else {return}
        server?.delegate = nil
        server = nil; channel = nil; busy = false; lastActivity = Date()
        if central.state == .poweredOn {status("Söker efter värden…");central.scanForPeripherals(withServices:[service])}
        else {status("Aktivera Bluetooth och tillåt J.GOLF i Inställningar")}
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String:Any], rssi RSSI: NSNumber) {
        guard central === client,server == nil else {return}
        central.stopScan(); server = peripheral; peripheral.delegate = self; lastActivity = Date()
        central.connect(peripheral)
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard central === client, peripheral === server else {return}
        peripheral.discoverServices([service])
    }
    func reconnect(_ central:CBCentralManager,_ peripheral:CBPeripheral) {
        guard central === client, peripheral === server else {return}
        centralManagerDidUpdateState(central)
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {reconnect(central,peripheral)}
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {reconnect(central,peripheral)}
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if peripheral === server, let svc = peripheral.services?.first(where:{$0.uuid == service}) {peripheral.discoverCharacteristics([dataID],for:svc)}
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === server else {return}
        channel = service.characteristics?.first(where:{$0.uuid == dataID}); tick()
    }
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === server else {return}
        lastActivity = Date()
        if let error = error {
            busy = false
            status((error as NSError).code == 3 ? "Namnet används. Lämna och välj ett annat namn." : "Rummet är fullt eller anslutningen bröts")
            return
        }
        peripheral.readValue(for:characteristic)
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === server else {return}
        busy = false
        guard error == nil, let data = characteristic.value, let (list,running) = GolfWire.parse(data) else {status("Synkar om med värden…");return}
        started = running
        lastActivity = Date()
        send(list)
    }
}
