/// Aynı tohumla her cihazda aynı diziyi üretir (mulberry32). Kürelerin deseni buna dayanır.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt32

    public init(seed: UInt32) { state = seed }

    public mutating func unit() -> Double {
        state &+= 0x6D2B_79F5
        var t = (state ^ (state >> 15)) &* (1 | state)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4_294_967_296
    }

    public mutating func next() -> UInt64 {
        let high = UInt64(unit() * 4_294_967_296), low = UInt64(unit() * 4_294_967_296)
        return high << 32 | low
    }
}
