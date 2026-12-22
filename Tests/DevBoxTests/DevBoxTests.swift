import XCTest
@testable import DevBox

final class DevBoxTests: XCTestCase {
    private let shanghaiTZ = TimeZone(identifier: "Asia/Shanghai")!
    private let utcTZ = TimeZone(secondsFromGMT: 0)!

    // MARK: - TimestampConverter Tests

    func testParse10DigitUnixTimestamp() {
        let result = TimestampConverter.parse(
            input: "1766373552",
            preferredUnit: .seconds,
            timeZone: shanghaiTZ
        )
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.seconds, 1766373552)
        XCTAssertEqual(result?.milliseconds, 1766373552000)
        XCTAssertEqual(result?.formattedLocal, "2025-12-22 11:19:12")
    }

    func testParse13DigitMillisecondTimestamp() {
        let result = TimestampConverter.parse(
            input: "1766373552000",
            preferredUnit: .seconds,
            timeZone: utcTZ
        )
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.seconds, 1766373552)
        XCTAssertEqual(result?.formattedLocal, "2025-12-22 03:19:12")
    }

    func testParseYearMonthDayHourString() {
        let r1 = TimestampConverter.parse(input: "2026-12-22 11", preferredUnit: .seconds, timeZone: shanghaiTZ)
        XCTAssertNotNil(r1)
        XCTAssertEqual(r1?.formattedLocal, "2026-12-22 11:00:00")

        let r2 = TimestampConverter.parse(input: "2026/12/22 11", preferredUnit: .seconds, timeZone: shanghaiTZ)
        XCTAssertNotNil(r2)
        XCTAssertEqual(r2?.seconds, r1?.seconds)

        let r3 = TimestampConverter.parse(input: "2026年12月22日 11时", preferredUnit: .seconds, timeZone: shanghaiTZ)
        XCTAssertNotNil(r3)
        XCTAssertEqual(r3?.seconds, r1?.seconds)

        let r4 = TimestampConverter.parse(input: "2026-12-22 11:30", preferredUnit: .seconds, timeZone: shanghaiTZ)
        XCTAssertNotNil(r4)
        XCTAssertEqual(r4?.formattedLocal, "2026-12-22 11:30:00")
    }

    func testParseISO8601() {
        let result = TimestampConverter.parse(
            input: "2026-12-22T03:00:00Z",
            preferredUnit: .seconds,
            timeZone: shanghaiTZ
        )
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.formattedLocal, "2026-12-22 11:00:00")
    }

    // MARK: - JsonProcessor Tests

    func testJsonFormatMinifyEscapeAndErrorLine() {
        let raw = #"{"b":1,"a":"hello"}"#
        let formatted = JsonProcessor.format(raw, indentSpaces: 2)
        if case .success(let str) = formatted {
            XCTAssertTrue(str.contains("\n"))
            XCTAssertTrue(str.contains("\"a\" : \"hello\"") || str.contains("\"a\": \"hello\""))
        } else {
            XCTFail("Expected valid JSON format")
        }

        let minified = JsonProcessor.minify("{\n  \"a\": 1,\n  \"b\": 2\n}")
        if case .success(let minStr) = minified {
            XCTAssertFalse(minStr.contains("\n"))
            XCTAssertFalse(minStr.contains(" "))
        } else {
            XCTFail("Expected valid JSON minify")
        }

        let escaped = JsonProcessor.escape("a\"b\nc")
        XCTAssertEqual(escaped, #"a\"b\nc"#)
        XCTAssertEqual(JsonProcessor.unescape(escaped), "a\"b\nc")

        let invalid = JsonProcessor.format("{\n  \"a\": \n}")
        if case .failure(let err) = invalid {
            XCTAssertNotNil(err.line)
        } else {
            XCTFail("Expected JSON error")
        }
    }

    // MARK: - UrlProcessor Tests

    func testUrlEncodeDecodeAndQueryParsing() {
        let encoded = UrlProcessor.encode("hello world&a=1", mode: .component)
        XCTAssertEqual(encoded, "hello%20world%26a%3D1")
        XCTAssertEqual(UrlProcessor.decode(encoded), "hello world&a=1")

        let params = UrlProcessor.parseQueryParameters(from: "https://example.com/api?q=dev%20box&lang=swift")
        XCTAssertEqual(params.count, 2)
        XCTAssertEqual(params[0].key, "q")
        XCTAssertEqual(params[0].value, "dev box")
        XCTAssertEqual(params[1].key, "lang")
        XCTAssertEqual(params[1].value, "swift")
    }

    // MARK: - Base64Processor Tests

    func testBase64StandardAndUrlSafe() {
        let text = "DevBox/Swift+macOS?"
        let std = Base64Processor.encode(text, urlSafe: false)
        XCTAssertEqual(Base64Processor.decode(std), text)

        let safe = Base64Processor.encode(text, urlSafe: true)
        XCTAssertFalse(safe.contains("+"))
        XCTAssertFalse(safe.contains("/"))
        XCTAssertFalse(safe.contains("="))
        XCTAssertEqual(Base64Processor.decode(safe), text)
    }

    // MARK: - UuidHashProcessor & NamingSuggestions Tests

    func testUuidAndHash() {
        let uuids = UuidHashProcessor.generateUUIDs(count: 3, uppercase: true, includeHyphens: false)
        XCTAssertEqual(uuids.count, 3)
        for u in uuids {
            XCTAssertEqual(u.count, 32)
            XCTAssertFalse(u.contains("-"))
            XCTAssertEqual(u, u.uppercased())
        }

        let hashes = UuidHashProcessor.computeHashes(for: "DevBox", uppercase: false)
        XCTAssertEqual(hashes.md5.count, 32)
        XCTAssertEqual(hashes.sha1.count, 40)
        XCTAssertEqual(hashes.sha256.count, 64)
        XCTAssertEqual(hashes.sha512.count, 128)
    }

    func testNamingSuggestions() {
        let naming = NamingSuggestions.generate(from: "user session token")
        XCTAssertEqual(naming?.camelCase, "userSessionToken")
        XCTAssertEqual(naming?.snakeCase, "user_session_token")
        XCTAssertEqual(naming?.pascalCase, "UserSessionToken")
        XCTAssertEqual(naming?.kebabCase, "user-session-token")
        XCTAssertEqual(naming?.constantCase, "USER_SESSION_TOKEN")
    }

    // MARK: - ClipboardRouter Tests

    func testClipboardRouterPriority() {
        let router = ClipboardRouter.shared
        XCTAssertEqual(router.detectBestMatch(for: "1766373552")?.tool.id, "timestamp")
        XCTAssertEqual(router.detectBestMatch(for: "2026-12-22 11")?.tool.id, "timestamp")
        XCTAssertEqual(router.detectBestMatch(for: #"{"ok":true}"#)?.tool.id, "json")
        XCTAssertEqual(router.detectBestMatch(for: "https://a.com?x=1%202")?.tool.id, "url")
    }
}
