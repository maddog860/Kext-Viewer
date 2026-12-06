import Foundation

@main
struct ParserTests {
    static func main() {
        // Fabricated fixture, not a real machine's identifiers.
        let fixture = """
        No variant specified, falling back to release
        Index Refs Address Size Wired Name (Version) UUID <Linked Against>
        1 139 0 0 0 com.apple.kpi.bsd (23.6.0) 00000000-0000-0000-0000-000000000001 <>
        123 1 0x0 0x2000 0x2000 org.example.Driver (2.5.3) 00000000-0000-0000-0000-000000000002 <1>
        124 0 0x0 0x1000 0x1000 org.example.Other (1.0) <1>
        125 0 unexpected row
        """
        let result = KextParser.parse(fixture)
        precondition(result.entries.count == 3)
        precondition(result.unrecognizedRows == 1)
        precondition(result.entries.filter(\.applePrefix).count == 1)
        let driver = result.entries.first { $0.identifier == "org.example.Driver" }!
        precondition(driver.name == "Driver" && driver.version == "2.5.3")
        precondition(driver.uuid == "00000000-0000-0000-0000-000000000002")
        precondition(result.entries.first { $0.name == "Other" }?.uuid == nil)
        precondition(KextParser.parse("not a listing").entries.isEmpty)
        print("Parser fixture checks passed.")
    }
}
