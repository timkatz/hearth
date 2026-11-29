import SwiftUI

/// The home grid. Tiles are placed in order, each taking the cells its size needs and
/// dropping into the first gap that fits, and the rows share the screen's height so
/// everything is on one screen.
struct TileGrid: Layout {
    var columns: Int
    var minimumRows: Int
    var spacing: CGFloat

    struct Span: LayoutValueKey {
        static let defaultValue = CGSize(width: 1, height: 1)
    }

    private func cells(for subviews: Subviews) -> (places: [(column: Int, row: Int, width: Int, height: Int)], rows: Int) {
        var taken: [[Bool]] = []
        var places: [(column: Int, row: Int, width: Int, height: Int)] = []
        func free(_ column: Int, _ row: Int, _ width: Int, _ height: Int) -> Bool {
            for r in row..<(row + height) {
                for c in column..<(column + width) where r < taken.count && taken[r][c] { return false }
            }
            return true
        }
        for subview in subviews {
            let span = subview[Span.self]
            let width = min(columns, max(1, Int(span.width)))
            let height = max(1, Int(span.height))
            var placed = false
            var row = 0
            while !placed {
                for column in 0...(columns - width) where free(column, row, width, height) {
                    while taken.count < row + height { taken.append(Array(repeating: false, count: columns)) }
                    for r in row..<(row + height) {
                        for c in column..<(column + width) { taken[r][c] = true }
                    }
                    places.append((column, row, width, height))
                    placed = true
                    break
                }
                row += 1
            }
        }
        return (places, max(minimumRows, taken.count))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = cells(for: subviews)
        let cellWidth = (bounds.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        let cellHeight = (bounds.height - spacing * CGFloat(layout.rows - 1)) / CGFloat(layout.rows)
        for (subview, place) in zip(subviews, layout.places) {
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

extension View {
    /// How many cells across and down this tile takes.
    func span(_ width: Int, _ height: Int) -> some View {
        layoutValue(key: TileGrid.Span.self, value: CGSize(width: width, height: height))
    }
}
