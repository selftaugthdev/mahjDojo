import Testing
@testable import Domain

@Test func tileIdentityValidation() {
    #expect(TileIdentity.suited(.dots, rank: 1).isValid)
    #expect(!TileIdentity.suited(.dots, rank: 10).isValid)
    #expect(!TileIdentity.flower(index: 0).isValid)
}

@Test func seatOrderIsCounterclockwise() {
    #expect(PlayerSeat.east.next == .south)
    #expect(PlayerSeat.north.next == .east)
}

