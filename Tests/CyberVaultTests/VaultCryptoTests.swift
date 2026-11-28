import XCTest
import CryptoKit
@testable import CyberVault

final class VaultCryptoTests: XCTestCase {
    func testEncryptDecryptRoundTrip() throws {
        let plaintext = "top secret vault contents".data(using: .utf8)!
        let salt = VaultCrypto.generateSalt()
        let key = try VaultCrypto.deriveKey(password: "correct horse battery staple", salt: salt, iterations: 10_000)

        let ciphertext = try VaultCrypto.encrypt(plaintext, key: key)
        XCTAssertNotEqual(ciphertext, plaintext)

        let decrypted = try VaultCrypto.decrypt(ciphertext, key: key)
        XCTAssertEqual(decrypted, plaintext)
    }

    func testWrongPasswordFailsToDecrypt() throws {
        let plaintext = "top secret vault contents".data(using: .utf8)!
        let salt = VaultCrypto.generateSalt()
        let rightKey = try VaultCrypto.deriveKey(password: "right password", salt: salt, iterations: 10_000)
        let wrongKey = try VaultCrypto.deriveKey(password: "wrong password", salt: salt, iterations: 10_000)

        let ciphertext = try VaultCrypto.encrypt(plaintext, key: rightKey)

        XCTAssertThrowsError(try VaultCrypto.decrypt(ciphertext, key: wrongKey)) { error in
            XCTAssertEqual(error as? VaultCryptoError, .decryptionFailed)
        }
    }

    func testSameSaltAndPasswordProducesSameKey() throws {
        let salt = VaultCrypto.generateSalt()
        let key1 = try VaultCrypto.deriveKey(password: "hunter2", salt: salt, iterations: 10_000)
        let key2 = try VaultCrypto.deriveKey(password: "hunter2", salt: salt, iterations: 10_000)

        let data = "check".data(using: .utf8)!
        let sealed = try VaultCrypto.encrypt(data, key: key1)
        let opened = try VaultCrypto.decrypt(sealed, key: key2)
        XCTAssertEqual(opened, data)
    }
}
