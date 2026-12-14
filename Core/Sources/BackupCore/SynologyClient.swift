import Foundation
import CryptoKit
import Security

/// Where the box is and who reads it. Lives in settings (iCloud is fine: no password in here).
public struct SynologyConfig: Codable, Equatable, Sendable {
    public var host: String
    public var port: Int
    public var account: String
    /// SHA-256 of the box's certificate, hex. Set only by an explicit "Trust this certificate" choice.
    public var pinnedCertificateSHA256: String?
    public init(host: String = "", port: Int = 5001, account: String = "", pinnedCertificateSHA256: String? = nil) {
        self.host = host; self.port = port; self.account = account; self.pinnedCertificateSHA256 = pinnedCertificateSHA256
    }
    /// The password is kept for this account ON THIS BOX: a changed address or port never gets the old password.
    public var keychainKey: String { "\(account)@\(host.trimmingCharacters(in: .whitespaces).lowercased()):\(port)" }
    public var isComplete: Bool { !host.trimmingCharacters(in: .whitespaces).isEmpty && !account.isEmpty }
}

/// The box settings as they travel in the shared library. A connection that was removed stays as an empty
/// config with a newer date, so a late device cannot bring it back.
public struct BoxSettings: Codable, Equatable, Sendable {
    public var config: SynologyConfig
    public var updatedAt: Date
    public init(config: SynologyConfig, updatedAt: Date) { self.config = config; self.updatedAt = updatedAt }
}

public enum SynologyError: Error, Equatable, Sendable {
    case notConfigured
    case noPassword
    case unreachable
    /// The certificate is not signed by a trusted authority and nothing is pinned yet. Show the fingerprint and ask.
    case certificateNotTrusted(fingerprint: String)
    /// A pinned certificate no longer matches. Never auto-accepted.
    case certificateChanged
    case loginFailed(code: Int)
    case twoStepRequired
    case noPermission
    case badAnswer
}

/// The password lives in the Keychain of this device only: never synced, never logged.
public enum SynologyKeychain {
    static let service = "AMSBackupManager.synology"
    public static func savePassword(_ password: String, account: String) -> Bool {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = Data(password.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        add[kSecAttrSynchronizable as String] = false
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }
    public static func password(account: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account,
                                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    public static func deletePassword(account: String) {
        SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account] as CFDictionary)
    }
}

/// Logs in with a read-only DSM account, reads the storage answer, logs out.
public struct SynologyClient: Sendable {
    public let config: SynologyConfig
    private let passwordProvider: @Sendable (String) -> String?

    public init(config: SynologyConfig, password: @escaping @Sendable (String) -> String? = { SynologyKeychain.password(account: $0) }) {
        self.config = config; self.passwordProvider = password
    }

    /// The one call a screen needs.
    public func readHealth(now: Date = Date()) async throws -> BoxHealth {
        guard config.isComplete else { throw SynologyError.notConfigured }
        guard let password = passwordProvider(config.keychainKey), !password.isEmpty else { throw SynologyError.noPassword }
        let session = Self.makeSession(pin: config.pinnedCertificateSHA256)
        defer { session.finishTasksAndInvalidate() }
        let sid = try await login(session, password: password)
        do {
            let answer = try await call(session, ["api": "SYNO.Storage.CGI.Storage", "version": "1", "method": "load_info", "_sid": sid])
            // 0.6 extras: never fail the reading; anything not understood stays nil.
            let share = try? await call(session, ["api": "SYNO.Core.Share", "version": "1", "method": "list", "additional": "[\"share_quota\"]", "_sid": sid])
            var upgrade = try? await call(session, ["api": "SYNO.Core.Upgrade.Server", "version": "1", "method": "check", "_sid": sid])
            if upgrade.flatMap(SynologyExtrasParser.update) == nil {
                upgrade = try? await call(session, ["api": "SYNO.Core.Upgrade", "version": "1", "method": "basic_status", "_sid": sid])
            }
            await logout(session, sid: sid)
            do {
                var health = try SynologyStorageParser.parse(answer, readAt: now)
                health.timeMachineShare = share.flatMap(SynologyExtrasParser.timeMachineShare)
                if let u = upgrade.flatMap(SynologyExtrasParser.update) { health.updateWaiting = u.waiting; health.updateVersion = u.version }
                return health
            }
            catch BoxParseError.apiError(let code) { throw code == 105 || code == 119 ? SynologyError.noPermission : SynologyError.badAnswer }
            catch { throw SynologyError.badAnswer }
        } catch {
            await logout(session, sid: sid)
            throw error
        }
    }

    /// "Test connection": logs in and out, reads nothing.
    public func testConnection() async throws {
        guard config.isComplete else { throw SynologyError.notConfigured }
        guard let password = passwordProvider(config.keychainKey), !password.isEmpty else { throw SynologyError.noPassword }
        let session = Self.makeSession(pin: config.pinnedCertificateSHA256)
        defer { session.finishTasksAndInvalidate() }
        let sid = try await login(session, password: password)
        await logout(session, sid: sid)
    }

    /// Step 1 of a self-signed box: connect WITHOUT sending any account or password and report the certificate's fingerprint.
    /// The screen shows it; only an explicit tap stores it as `pinnedCertificateSHA256`.
    public static func certificateFingerprint(host: String, port: Int) async throws -> String {
        let delegate = PinDelegate(pin: nil, capture: true)
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        guard let url = URL(string: "https://\(host):\(port)/webapi/query.cgi?api=SYNO.API.Info&version=1&method=query&query=SYNO.API.Auth") else { throw SynologyError.notConfigured }
        do { _ = try await session.data(from: url) } catch {
            if let fp = delegate.captured { return fp }
            throw SynologyError.unreachable
        }
        if let fp = delegate.captured { return fp }
        throw SynologyError.unreachable
    }

    // MARK: private

    private var base: URL? { URL(string: "https://\(config.host.trimmingCharacters(in: .whitespaces)):\(config.port)/webapi/entry.cgi") }

    private func login(_ s: URLSession, password: String) async throws -> String {
        let data = try await call(s, ["api": "SYNO.API.Auth", "version": "6", "method": "login", "account": config.account,
                                      "passwd": password, "session": "AMSBackupManager", "format": "sid"])
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw SynologyError.badAnswer }
        if (root["success"] as? Bool) == true, let sid = (root["data"] as? [String: Any])?["sid"] as? String, !sid.isEmpty { return sid }
        let code = ((root["error"] as? [String: Any])?["code"] as? NSNumber)?.intValue ?? 0
        // Auth codes (community-known): 402 no permission, 403/404/406 two-step verification.
        switch code {
        case 402: throw SynologyError.noPermission
        case 403, 404, 406: throw SynologyError.twoStepRequired
        default: throw SynologyError.loginFailed(code: code)
        }
    }

    private func logout(_ s: URLSession, sid: String) async {
        _ = try? await call(s, ["api": "SYNO.API.Auth", "version": "6", "method": "logout", "session": "AMSBackupManager", "_sid": sid])
    }

    /// POST with a form body: the password never appears in a URL, so it cannot land in a log.
    private func call(_ s: URLSession, _ params: [String: String]) async throws -> Data {
        guard let url = base else { throw SynologyError.notConfigured }
        var req = URLRequest(url: url, timeoutInterval: 20)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var allowed = CharacterSet.alphanumerics; allowed.insert(charactersIn: "-._~")
        req.httpBody = params.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }.joined(separator: "&").data(using: .utf8)
        do {
            let (data, resp) = try await s.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw SynologyError.unreachable }
            return data
        } catch let e as SynologyError { throw e }
        catch {
            if let d = s.delegate as? PinDelegate, let failure = d.failure { throw failure }
            throw SynologyError.unreachable
        }
    }

    static func makeSession(pin: String?) -> URLSession {
        URLSession(configuration: .ephemeral, delegate: PinDelegate(pin: pin, capture: false), delegateQueue: nil)
    }
}

/// Normal system trust first. Only if the system does not trust the certificate AND a pin is stored AND it matches, accept.
/// Anything else fails; "trust everything" does not exist here.
final class PinDelegate: NSObject, URLSessionDelegate, @unchecked Sendable {
    let pin: String?
    let capture: Bool
    private let lock = NSLock()
    private var _captured: String?, _failure: SynologyError?
    var captured: String? { lock.lock(); defer { lock.unlock() }; return _captured }
    var failure: SynologyError? { lock.lock(); defer { lock.unlock() }; return _failure }
    init(pin: String?, capture: Bool) { self.pin = pin?.lowercased(); self.capture = capture }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil); return
        }
        let fp = Self.fingerprint(trust)
        if capture {
            lock.lock(); _captured = fp; lock.unlock()
            completionHandler(.cancelAuthenticationChallenge, nil); return   // nothing is sent to the box
        }
        if SecTrustEvaluateWithError(trust, nil) { completionHandler(.performDefaultHandling, nil); return }
        if let pin, let fp {
            if pin == fp { completionHandler(.useCredential, URLCredential(trust: trust)); return }
            lock.lock(); _failure = .certificateChanged; lock.unlock()
        } else if let fp {
            lock.lock(); _failure = .certificateNotTrusted(fingerprint: fp); lock.unlock()
        }
        completionHandler(.cancelAuthenticationChallenge, nil)
    }

    static func fingerprint(_ trust: SecTrust) -> String? {
        guard let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate], let leaf = chain.first else { return nil }
        return SHA256.hash(data: SecCertificateCopyData(leaf) as Data).map { String(format: "%02x", $0) }.joined()
    }
}
