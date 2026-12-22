import Foundation
import SwiftUI
import Network
#if canImport(GoogleCast)
import GoogleCast
#endif

// MARK: - Chromecast Manager (GoogleCast SDK + Local Relay Support)

@MainActor
final class CastManager: NSObject, ObservableObject {
    static let shared = CastManager()

    @Published private(set) var isConnected: Bool = false
    @Published private(set) var connectedDeviceName: String? = nil

    private override init() {
        super.init()
    }

    func configure() {
        #if canImport(GoogleCast)
        let criteria = GCKDiscoveryCriteria(applicationID: kGCKDefaultMediaReceiverApplicationID)
        let options = GCKCastOptions(discoveryCriteria: criteria)
        options.physicalVolumeButtonsWillControlDeviceVolume = true
        GCKCastContext.setSharedInstanceWith(options)
        GCKCastContext.sharedInstance().sessionManager.add(self)
        GCKCastContext.sharedInstance().discoveryManager.startDiscovery()
        #endif
    }

    func cast(channel: Channel, displayName: String, useLocalRelay: Bool) {
        #if canImport(GoogleCast)
        guard let session = GCKCastContext.sharedInstance().sessionManager.currentCastSession,
              let remoteClient = session.remoteMediaClient else {
            return
        }

        var targetURL = channel.streamURL
        if useLocalRelay, let relayed = LocalCastRelay.shared.relayURL(for: channel.streamURL, userAgent: channel.userAgent) {
            targetURL = relayed
        }

        let metadata = GCKMediaMetadata(metadataType: .generic)
        metadata.setString(displayName, forKey: kGCKMetadataKeyTitle)
        metadata.setString(channel.group, forKey: kGCKMetadataKeySubtitle)
        if let logo = channel.logoURL {
            metadata.addImage(GCKImage(url: logo, width: 480, height: 480))
        }

        let builder = GCKMediaInformationBuilder(contentURL: targetURL)
        builder.streamType = .live
        let lower = targetURL.absoluteString.lowercased()
        builder.contentType = lower.contains(".ts") ? "video/mp2t" : "application/x-mpegurl"
        builder.metadata = metadata

        let request = GCKMediaLoadRequestDataBuilder()
        request.mediaInformation = builder.build()
        request.autoplay = true
        remoteClient.loadMedia(with: request.build())
        #endif
    }

    func togglePlayPause() {
        #if canImport(GoogleCast)
        guard let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient else { return }
        if client.mediaStatus?.playerState == .playing {
            client.pause()
        } else {
            client.play()
        }
        #endif
    }

    func stopCasting() {
        #if canImport(GoogleCast)
        GCKCastContext.sharedInstance().sessionManager.endSessionAndStopCasting(true)
        #endif
    }
}

#if canImport(GoogleCast)
extension CastManager: GCKSessionManagerListener {
    nonisolated func sessionManager(_ sessionManager: GCKSessionManager, didStart session: GCKCastSession) {
        Task { @MainActor in
            self.isConnected = true
            self.connectedDeviceName = session.device.friendlyName
        }
    }

    nonisolated func sessionManager(_ sessionManager: GCKSessionManager, didResumeCastSession session: GCKCastSession) {
        Task { @MainActor in
            self.isConnected = true
            self.connectedDeviceName = session.device.friendlyName
        }
    }

    nonisolated func sessionManager(_ sessionManager: GCKSessionManager, didEnd session: GCKCastSession, withError error: Error?) {
        Task { @MainActor in
            self.isConnected = false
            self.connectedDeviceName = nil
        }
    }
}
#endif

// MARK: - SwiftUI Native Chromecast Button

struct CastRouteButton: UIViewRepresentable {
    var tint: UIColor = .white

    func makeUIView(context: Context) -> UIView {
        #if canImport(GoogleCast)
        let btn = GCKUICastButton(frame: CGRect(x: 0, y: 0, width: 32, height: 32))
        btn.tintColor = tint
        return btn
        #else
        let btn = UIView(frame: .zero)
        btn.isHidden = true
        return btn
        #endif
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        #if canImport(GoogleCast)
        uiView.tintColor = tint
        #endif
    }
}

// MARK: - Lightweight Local HTTP Relay (Injects CORS & Custom User-Agent for IPTV on Chromecast)

final class LocalCastRelay {
    static let shared = LocalCastRelay()
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.fjordsports.castrelay")
    private var port: UInt16 = 0
    private var activeTargetURL: URL?
    private var activeUserAgent: String?

    private init() {}

    func relayURL(for upstream: URL, userAgent: String?) -> URL? {
        activeTargetURL = upstream
        activeUserAgent = userAgent
        startIfNeeded()
        guard port > 0, let ip = Self.wifiIPv4Address() else { return nil }
        return URL(string: "http://\(ip):\(port)/stream.m3u8")
    }

    private func startIfNeeded() {
        guard listener == nil else { return }
        do {
            let l = try NWListener(using: .tcp)
            l.stateUpdateHandler = { [weak self] state in
                if case .ready = state {
                    self?.port = l.port?.rawValue ?? 0
                }
            }
            l.newConnectionHandler = { [weak self] conn in
                self?.handle(connection: conn)
            }
            l.start(queue: queue)
            listener = l
        } catch {
            print("LocalCastRelay error: \(error.localizedDescription)")
        }
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, _ in
            guard let self, let data, let reqText = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }
            let firstLine = reqText.components(separatedBy: "\r\n").first ?? ""
            let parts = firstLine.components(separatedBy: " ")
            let method = parts.first ?? "GET"
            let path = parts.count > 1 ? parts[1] : "/stream.m3u8"

            if method == "OPTIONS" {
                let cors = "HTTP/1.1 204 No Content\r\nAccess-Control-Allow-Origin: *\r\nAccess-Control-Allow-Methods: GET, OPTIONS\r\nAccess-Control-Allow-Headers: *\r\nConnection: close\r\n\r\n"
                connection.send(content: cors.data(using: .utf8), completion: .contentProcessed { _ in connection.cancel() })
                return
            }

            let upstream: URL?
            if path.hasPrefix("/proxy?u="),
               let encoded = path.replacingOccurrences(of: "/proxy?u=", with: "").removingPercentEncoding {
                upstream = URL(string: encoded)
            } else {
                upstream = self.activeTargetURL
            }

            guard let target = upstream else {
                connection.cancel()
                return
            }

            var req = URLRequest(url: target, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            if let ua = self.activeUserAgent, !ua.isEmpty {
                req.setValue(ua, forHTTPHeaderField: "User-Agent")
            }

            URLSession.shared.dataTask(with: req) { body, response, _ in
                guard let body else {
                    connection.cancel()
                    return
                }
                let mime = (response as? HTTPURLResponse)?.mimeType ?? "application/vnd.apple.mpegurl"
                var payload = body
                if (mime.contains("mpegurl") || target.pathExtension.lowercased() == "m3u8"),
                   let manifest = String(data: body, encoding: .utf8),
                   let ip = Self.wifiIPv4Address(), self.port > 0 {
                    let rewritten = self.rewriteManifest(manifest, baseURL: target, localHost: "http://\(ip):\(self.port)")
                    payload = rewritten.data(using: .utf8) ?? body
                }
                let header = "HTTP/1.1 200 OK\r\nContent-Type: \(mime)\r\nContent-Length: \(payload.count)\r\nAccess-Control-Allow-Origin: *\r\nConnection: close\r\n\r\n"
                var out = Data(header.utf8)
                out.append(payload)
                connection.send(content: out, completion: .contentProcessed { _ in connection.cancel() })
            }.resume()
        }
    }

    private func rewriteManifest(_ manifest: String, baseURL: URL, localHost: String) -> String {
        let lines = manifest.components(separatedBy: .newlines)
        return lines.map { line -> String in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { return line }
            if let resolved = URL(string: trimmed, relativeTo: baseURL)?.absoluteURL,
               let encoded = resolved.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                return "\(localHost)/proxy?u=\(encoded)"
            }
            return line
        }.joined(separator: "\n")
    }

    private static func wifiIPv4Address() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let addr = current.pointee.ifa_addr.pointee
            if (flags & (IFF_UP | IFF_RUNNING | IFF_LOOPBACK)) == (IFF_UP | IFF_RUNNING),
               addr.sa_family == UInt8(AF_INET) {
                let name = String(cString: current.pointee.ifa_name)
                if name == "en0" || name == "en1" {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    if getnameinfo(current.pointee.ifa_addr, socklen_t(addr.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST) == 0 {
                        address = String(cString: hostname)
                        break
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return address
    }
}
