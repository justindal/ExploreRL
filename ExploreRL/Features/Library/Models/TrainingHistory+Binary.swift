import Foundation

nonisolated extension TrainingHistory {
    private static let signature = Data("XRLH".utf8)
    private static let binaryVersion: UInt32 = 1

    func encoded() throws -> Data {
        let stored = Metric.allCases.filter { !self[$0].values.isEmpty }
        var body = Data()
        body.append(integers: [UInt32(stored.count)])
        for metric in stored {
            let name = Data(metric.rawValue.utf8)
            body.append(integers: [UInt8(name.count)])
            body.append(name)
            body.append(integers: [UInt32(self[metric].values.count)])
            body.append(integers: self[metric].steps.map(Int64.init))
            body.append(integers: self[metric].values.map(\.bitPattern))
        }
        var data = Self.signature
        data.append(integers: [Self.binaryVersion])
        data.append(try (body as NSData).compressed(using: .lzfse) as Data)
        return data
    }

    init(data: Data) throws {
        self.init()
        var header = BinaryReader(data)
        guard try header.bytes(Self.signature.count) == Self.signature else {
            throw SessionReadError.damagedCharts
        }
        guard try header.integers(UInt32.self, count: 1)[0] <= Self.binaryVersion else {
            throw SessionReadError.newerVersion
        }
        guard let body = try? (header.rest as NSData).decompressed(using: .lzfse) as Data else {
            throw SessionReadError.damagedCharts
        }
        var reader = BinaryReader(body)
        for _ in 0..<(try reader.integers(UInt32.self, count: 1)[0]) {
            let nameLength = Int(try reader.integers(UInt8.self, count: 1)[0])
            let name = String(decoding: try reader.bytes(nameLength), as: UTF8.self)
            let count = Int(try reader.integers(UInt32.self, count: 1)[0])
            let steps = try reader.integers(Int64.self, count: count).map(Int.init)
            let values = try reader.integers(UInt64.self, count: count)
                .map(Double.init(bitPattern:))
            if let metric = Metric(rawValue: name) {
                self[metric] = Series(steps: steps, values: values)
            }
        }
        guard reader.rest.isEmpty else { throw SessionReadError.damagedCharts }
    }
}

private nonisolated struct BinaryReader {
    private(set) var rest: Data

    init(_ data: Data) {
        rest = data
    }

    mutating func bytes(_ count: Int) throws -> Data {
        guard count <= rest.count else { throw SessionReadError.damagedCharts }
        defer { rest = rest.dropFirst(count) }
        return rest.prefix(count)
    }

    mutating func integers<Value: FixedWidthInteger>(_: Value.Type, count: Int) throws -> [Value] {
        let data = try bytes(count * MemoryLayout<Value>.size)
        return [Value](unsafeUninitializedCapacity: count) { buffer, initialized in
            data.copyBytes(to: UnsafeMutableRawBufferPointer(buffer))
            initialized = count
        }
        .map(Value.init(littleEndian:))
    }
}

private nonisolated extension Data {
    mutating func append<Value: FixedWidthInteger>(integers: [Value]) {
        integers.map(\.littleEndian).withUnsafeBytes { append(contentsOf: $0) }
    }
}
