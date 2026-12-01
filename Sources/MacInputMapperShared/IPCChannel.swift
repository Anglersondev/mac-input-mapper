import CryptoKit
import Darwin
import Foundation
import Security

/// One signed peer over a Unix-domain stream. All socket and authentication work runs
/// off the input thread. Only a bounded, decoded frame is dispatched to the main queue.
public final class IPCChannel {
    public enum Role { case settings, helper }
    public var onMessage: ((IPC.Message, [String: Any]) -> Void)?
    public var onConnection: ((Bool) -> Void)?

    private static let maxFrameSize = 65_536
    private let role: Role
    private let expectedPeer: URL
    private let peerRequirement: SecRequirement?
    private let socketPath: String
    private let queue = DispatchQueue(label: "input-mapper.ipc", qos: .utility)
    private var listener: DispatchSourceRead?
    private var listenerLock: Int32 = -1
    private var peer: DispatchSourceRead?
    private var received = Data()
    private var connecting = false
    private var stopped = false

    public init(role: Role, ownBundle: URL = Bundle.main.bundleURL) {
        self.role = role
        let app = role == .settings ? ownBundle : IPC.appURL(fromHelper: ownBundle)
        let expected = role == .settings ? IPC.helperURL(fromApp: app) : app
        let identifier = role == .settings ? IPC.helperBundleID : IPC.appBundleID
        expectedPeer = expected
        peerRequirement = Self.installedRequirement(expected, identifier: identifier)
        let canonicalPath = app.resolvingSymlinksInPath().standardizedFileURL.path
        let hash = SHA256.hash(data: Data(canonicalPath.utf8)).prefix(10).map { String(format: "%02x", $0) }.joined()
        socketPath = FileManager.default.temporaryDirectory.appendingPathComponent("mim-\(hash).sock").path
    }

    public func start() {
        queue.async { [weak self] in
            guard let self, !self.stopped else { return }
            if self.role == .helper {
                self.listen()
            } else if self.peer == nil && !self.connecting {
                self.connecting = true
                self.connect(remaining: 15)
            }
        }
    }

    public func stop() {
        queue.async { [self] in
            stopped = true
            disconnect(notify: false)
            if let listener {
                unlink(socketPath)
                listener.cancel()
                self.listener = nil
            }
            if listenerLock >= 0 {
                close(listenerLock)
                listenerLock = -1
            }
        }
    }

    public func send(_ command: IPC.Command) {
        send(.command, ["cmd": command.rawValue])
    }

    public func send(_ type: IPC.Message, _ fields: [String: Any] = [:]) {
        guard var bytes = try? JSONSerialization.data(withJSONObject: ["type": type.rawValue, "fields": fields]),
              bytes.count < Self.maxFrameSize else { return }
        bytes.append(0x0A)
        let frame = bytes
        queue.async { [weak self] in
            guard let self, let handle = self.peer?.handle else { return }
            let sent = frame.withUnsafeBytes { raw -> Int in
                guard let address = raw.baseAddress else { return 0 }
                return Darwin.send(Int32(handle), address, raw.count, MSG_DONTWAIT)
            }
            // A stalled peer must never queue an unbounded amount of diagnostic output.
            if sent != frame.count { self.disconnect() }
        }
    }

    private func listen() {
        guard listener == nil, let address = Self.address(socketPath),
              let descriptor = Self.makeSocket() else { return }
        let lock = open(socketPath + ".lock", O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard lock >= 0 else { close(descriptor); return }
        guard flock(lock, LOCK_EX | LOCK_NB) == 0 else {
            close(lock)
            close(descriptor)
            return
        }
        var metadata = stat()
        if lstat(socketPath, &metadata) == 0 {
            guard metadata.st_uid == geteuid(), metadata.st_mode & S_IFMT == S_IFSOCK,
                  unlink(socketPath) == 0 else { close(lock); close(descriptor); return }
        }
        let bound = Self.withAddress(address) { Darwin.bind(descriptor, $0, $1) == 0 }
        guard bound, chmod(socketPath, S_IRUSR | S_IWUSR) == 0, Darwin.listen(descriptor, 4) == 0 else {
            if bound { unlink(socketPath) }
            close(lock)
            close(descriptor)
            return
        }
        listenerLock = lock
        _ = fcntl(descriptor, F_SETFL, O_NONBLOCK)
        let source = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: queue)
        source.setEventHandler { [weak self] in
            guard let self else { return }
            let accepted = accept(descriptor, nil, nil)
            guard accepted >= 0 else { return }
            Self.configure(accepted)
            guard let requirement = self.peerRequirement,
                  Self.isTrustedPeer(accepted, expected: self.expectedPeer, requirement: requirement)
            else { close(accepted); return }
            self.attach(accepted)
        }
        source.setCancelHandler { close(descriptor) }
        listener = source
        source.resume()
    }

    private func connect(remaining: Int) {
        guard !stopped, let address = Self.address(socketPath),
              let descriptor = Self.makeSocket() else { connecting = false; return }
        let connected = Self.withAddress(address) { Darwin.connect(descriptor, $0, $1) == 0 }
        if connected, let peerRequirement, Self.isTrustedPeer(descriptor, expected: expectedPeer, requirement: peerRequirement) {
            connecting = false
            attach(descriptor)
            return
        }
        close(descriptor)
        if remaining > 0 {
            queue.asyncAfter(deadline: .now() + .milliseconds(200)) { [weak self] in
                self?.connect(remaining: remaining - 1)
            }
        } else {
            connecting = false
            notify(false)
        }
    }

    private func attach(_ descriptor: Int32) {
        disconnect()
        let source = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: queue)
        source.setEventHandler { [weak self] in self?.read(descriptor) }
        source.setCancelHandler { close(descriptor) }
        peer = source
        source.resume()
        notify(true)
    }

    private func read(_ descriptor: Int32) {
        guard peer?.handle == UInt(descriptor) else { return }
        var buffer = [UInt8](repeating: 0, count: 8192)
        let count = buffer.withUnsafeMutableBytes { recv(descriptor, $0.baseAddress, $0.count, MSG_DONTWAIT) }
        if count < 0 && (errno == EAGAIN || errno == EINTR) { return }
        guard count > 0 else { disconnect(); return }
        received.append(contentsOf: buffer.prefix(count))
        while let end = received.firstIndex(of: 0x0A) {
            guard end - received.startIndex < Self.maxFrameSize,
                  let payload = try? JSONSerialization.jsonObject(with: received.prefix(upTo: end)),
                  let object = payload as? [String: Any],
                  let wire = object["type"] as? String, let kind = IPC.Message(rawValue: wire),
                  let fields = object["fields"] as? [String: Any] else { disconnect(); return }
            received.removeSubrange(received.startIndex ... end)
            DispatchQueue.main.async { [weak self] in self?.onMessage?(kind, fields) }
        }
        if received.count >= Self.maxFrameSize { disconnect() }
    }

    private func disconnect(notify shouldNotify: Bool = true) {
        guard let peer else { return }
        self.peer = nil
        received.removeAll(keepingCapacity: true)
        peer.cancel()
        if shouldNotify { notify(false) }
    }

    private func notify(_ connected: Bool) {
        DispatchQueue.main.async { [weak self] in self?.onConnection?(connected) }
    }

    private static func isTrustedPeer(_ descriptor: Int32, expected url: URL, requirement: SecRequirement) -> Bool {
        var uid: uid_t = 0, group: gid_t = 0
        guard getpeereid(descriptor, &uid, &group) == 0, uid == geteuid() else { return false }
        var token = audit_token_t()
        var size = socklen_t(MemoryLayout.size(ofValue: token))
        guard getsockopt(descriptor, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &size) == 0,
              Int(size) == MemoryLayout.size(ofValue: token) else { return false }
        let audit = withUnsafeBytes(of: token) { Data($0) }
        var running: SecCode?
        var runningPath: CFURL?
        var runningStatic: SecStaticCode?
        guard SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributeAudit: audit] as CFDictionary, [], &running) == errSecSuccess,
              let running, SecCodeCopyStaticCode(running, [], &runningStatic) == errSecSuccess,
              let runningStatic, SecCodeCopyPath(runningStatic, [], &runningPath) == errSecSuccess,
              let runningPath,
              (runningPath as URL).resolvingSymlinksInPath().standardizedFileURL.path
                == url.resolvingSymlinksInPath().standardizedFileURL.path else { return false }
        return SecCodeCheckValidity(running, [], requirement) == errSecSuccess
    }

    private static func installedRequirement(_ url: URL, identifier: String) -> SecRequirement? {
        var candidate: SecStaticCode?
        guard SecStaticCodeCreateWithPath(url as CFURL, [], &candidate) == errSecSuccess,
              let candidate,
              SecStaticCodeCheckValidity(candidate, SecCSFlags(rawValue: kSecCSStrictValidate), nil) == errSecSuccess
        else { return nil }
        var signing: CFDictionary?
        guard SecCodeCopySigningInformation(candidate, SecCSFlags(rawValue: kSecCSSigningInformation), &signing) == errSecSuccess,
              let properties = signing as? [String: Any],
              properties[kSecCodeInfoIdentifier as String] as? String == identifier,
              let hash = properties[kSecCodeInfoUnique as String] as? Data,
              !hash.isEmpty else { return nil }
        let hex = hash.map { String(format: "%02x", $0) }.joined()
        let expression = "identifier \"\(identifier)\" and cdhash H\"\(hex)\""
        var requirement: SecRequirement?
        guard SecRequirementCreateWithString(expression as CFString, [], &requirement) == errSecSuccess
        else { return nil }
        return requirement
    }

    private static func makeSocket() -> Int32? {
        let descriptor = socket(AF_UNIX, SOCK_STREAM, 0)
        guard descriptor >= 0 else { return nil }
        configure(descriptor)
        return descriptor
    }

    private static func configure(_ descriptor: Int32) {
        var on: Int32 = 1
        setsockopt(descriptor, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        _ = fcntl(descriptor, F_SETFD, FD_CLOEXEC)
    }

    private static func address(_ path: String) -> sockaddr_un? {
        let bytes = Array(path.utf8CString)
        var addr = sockaddr_un()
        guard bytes.count <= MemoryLayout.size(ofValue: addr.sun_path) else { return nil }
        addr.sun_family = sa_family_t(AF_UNIX)
        addr.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        withUnsafeMutableBytes(of: &addr.sun_path) { $0.copyBytes(from: bytes.map(UInt8.init(bitPattern:))) }
        return addr
    }

    private static func withAddress<T>(_ address: sockaddr_un, _ call: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T {
        let length = socklen_t(address.sun_len)
        var address = address
        return withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                call($0, length)
            }
        }
    }
}
