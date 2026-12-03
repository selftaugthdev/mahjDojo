import Foundation
import Testing
@testable import Domain

@Test func tileIdentityValidation() {
    #expect(TileIdentity.suited(.dots, rank: 1).isValid)
    #expect(!TileIdentity.suited(.dots, rank: 10).isValid)
    #expect(TileIdentity.flower.isValid)
    #expect(TileIdentity(code: "dots-10") == nil)
}

@Test func tileCodesArePortableAndFlowersShareOneLogicalIdentity() throws {
    let data = try JSONEncoder().encode(TileIdentity.suited(.bams, rank: 5))
    #expect(String(decoding: data, as: UTF8.self) == "\"bams-5\"")
    #expect(try JSONDecoder().decode(TileIdentity.self, from: data) == .suited(.bams, rank: 5))
    #expect(Dragon.red.associatedSuit == .craks)
    #expect(Dragon.green.associatedSuit == .bams)
    #expect(Dragon.white.associatedSuit == .dots)
}

@Test func seatOrderIsCounterclockwise() {
    #expect(PlayerSeat.east.next == .south)
    #expect(PlayerSeat.north.next == .east)
}
