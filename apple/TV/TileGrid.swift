import SwiftUI

/// Where one tile sits on the grid, in cells.
struct GridPlace: Equatable {
    let column: Int
    let row: Int
    let width: Int
    let height: Int

    var centerX: Double { Double(column) + Double(width) / 2 }
    var centerY: Double { Double(row) + Double(height) / 2 }
}

/// Tiles are placed in order, each taking the cells its size needs and dropping into the
/// first gap that fits: the same packing the web app's grid does.
func packTiles(_ widgets: [Widget], columns: Int) -> (places: [GridPlace], rows: Int) {
    var taken: [[Bool]] = []
    var places: [GridPlace] = []
    func free(_ column: Int, _ row: Int, _ width: Int, _ height: Int) -> Bool {
        for r in row..<(row + height) {
            for c in column..<(column + width) where r < taken.count && taken[r][c] { return false }
        }
        return true
    }
    for widget in widgets {
        let width = min(columns, max(1, widget.w))
        let height = max(1, widget.h)
        var placed = false
        var row = 0
        while !placed {
            for column in 0...(columns - width) where free(column, row, width, height) {
                while taken.count < row + height { taken.append(Array(repeating: false, count: columns)) }
                for r in row..<(row + height) {
                    for c in column..<(column + width) { taken[r][c] = true }
                }
                places.append(GridPlace(column: column, row: row, width: width, height: height))
                placed = true
                break
            }
            row += 1
        }
    }
    return (places, taken.count)
}

enum MoveDirection {
    case up, down, left, right
}

/// The tile the remote should land on when moved one way from `from`: the nearest one in
/// that direction, preferring those that line up with where you are. Unlike the system's
/// focus search, this always finds a tile if there is any in that direction at all.
func nextTile(from: GridPlace, toward direction: MoveDirection, among places: [GridPlace]) -> Int? {
    var best: (index: Int, score: Double)?
    for (index, place) in places.enumerated() where place != from {
        let ahead: Double
        let overlap: Int
        let sideways: Double
        switch direction {
        case .right:
            guard place.column >= from.column + from.width else { continue }
            ahead = Double(place.column - (from.column + from.width))
            overlap = min(from.row + from.height, place.row + place.height) - max(from.row, place.row)
            sideways = abs(place.centerY - from.centerY)
        case .left:
            guard place.column + place.width <= from.column else { continue }
            ahead = Double(from.column - (place.column + place.width))
            overlap = min(from.row + from.height, place.row + place.height) - max(from.row, place.row)
            sideways = abs(place.centerY - from.centerY)
        case .down:
            guard place.row >= from.row + from.height else { continue }
            ahead = Double(place.row - (from.row + from.height))
            overlap = min(from.column + from.width, place.column + place.width) - max(from.column, place.column)
            sideways = abs(place.centerX - from.centerX)
        case .up:
            guard place.row + place.height <= from.row else { continue }
            ahead = Double(from.row - (place.row + place.height))
            overlap = min(from.column + from.width, place.column + place.width) - max(from.column, place.column)
            sideways = abs(place.centerX - from.centerX)
        }
        // Lined-up tiles win; among the rest, the closest. Distance ahead counts most.
        let score = (overlap > 0 ? 0 : 100) + ahead * 10 + sideways
        if best == nil || score < best!.score { best = (index, score) }
    }
    return best?.index
}

/// Lays tiles out at the places worked out for them, the rows sharing the screen's height.
struct TileGrid: Layout {
    var columns: Int
    var rows: Int
    var places: [GridPlace]
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cellWidth = (bounds.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        let cellHeight = (bounds.height - spacing * CGFloat(rows - 1)) / CGFloat(max(1, rows))
        for (subview, place) in zip(subviews, places) {
            let size = CGSize(
                width: cellWidth * CGFloat(place.width) + spacing * CGFloat(place.width - 1),
                height: cellHeight * CGFloat(place.height) + spacing * CGFloat(place.height - 1)
            )
            let origin = CGPoint(
                x: bounds.minX + CGFloat(place.column) * (cellWidth + spacing),
                y: bounds.minY + CGFloat(place.row) * (cellHeight + spacing)
            )
            subview.place(at: origin, proposal: ProposedViewSize(size))
        }
    }
}
