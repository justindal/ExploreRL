nonisolated struct SlidingTiles: Equatable {
    struct Tile: Identifiable, Equatable {
        let id: Int
        var value: Int
        var cell: Int
        var merges = 0
        var isAbsorbed = false
    }

    static let side = 4

    private(set) var tiles: [Tile] = []
    private var nextID = 0

    init(_ values: [Int] = []) {
        place(values)
    }

    var values: [Int] {
        var values = [Int](repeating: 0, count: Self.side * Self.side)
        for tile in tiles where !tile.isAbsorbed { values[tile.cell] = tile.value }
        return values
    }

    mutating func slide(_ direction: PlayDirection, to values: [Int]) {
        tiles.removeAll(where: \.isAbsorbed)
        for line in 0..<Self.side { slide(cells(in: line, toward: direction)) }
        let moved = self.values
        guard zip(moved, values).allSatisfy({ $0 == 0 || $0 == $1 }) else {
            tiles = []
            place(values)
            return
        }
        for (cell, value) in values.enumerated() where value != 0 && moved[cell] == 0 {
            add(value, at: cell)
        }
    }

    private mutating func slide(_ cells: [Int]) {
        let line = cells.compactMap { cell in tiles.firstIndex { $0.cell == cell } }
        var target = 0
        var position = 0
        while position < line.count {
            let first = line[position]
            tiles[first].cell = cells[target]
            if position + 1 < line.count, tiles[first].value == tiles[line[position + 1]].value {
                let second = line[position + 1]
                tiles[second].cell = cells[target]
                tiles[second].isAbsorbed = true
                tiles[first].value *= 2
                tiles[first].merges += 1
                position += 1
            }
            position += 1
            target += 1
        }
    }

    private func cells(in line: Int, toward direction: PlayDirection) -> [Int] {
        let steps = Array(0..<Self.side)
        return switch direction {
        case .up: steps.map { $0 * Self.side + line }
        case .down: steps.reversed().map { $0 * Self.side + line }
        case .left: steps.map { line * Self.side + $0 }
        case .right: steps.reversed().map { line * Self.side + $0 }
        }
    }

    private mutating func place(_ values: [Int]) {
        for (cell, value) in values.enumerated() where value != 0 { add(value, at: cell) }
    }

    private mutating func add(_ value: Int, at cell: Int) {
        tiles.append(Tile(id: nextID, value: value, cell: cell))
        nextID += 1
    }
}
