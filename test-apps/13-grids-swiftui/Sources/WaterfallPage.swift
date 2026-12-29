import SwiftUI

/// Tile heights shared by both apps, so the columns fill the same way.
let waterfallHeights: [CGFloat] = [120, 180, 90, 150, 210, 100, 160, 130, 190, 110, 140, 170, 95, 200, 125, 155]

/// Puts each subview in the shortest of two columns.
struct WaterfallLayout: Layout {
    private func frames(width: CGFloat, subviews: Subviews) -> (frames: [CGRect], height: CGFloat) {
        let column = (width - 12) / 2
        var bottoms: [CGFloat] = [0, 0]
        let frames = subviews.map { subview in
            let index = bottoms[0] <= bottoms[1] ? 0 : 1
            let height = subview.sizeThatFits(ProposedViewSize(width: column, height: nil)).height
            let frame = CGRect(x: CGFloat(index) * (column + 12), y: bottoms[index], width: column, height: height)
            bottoms[index] = frame.maxY + 12
            return frame
        }
        return (frames, bottoms.max()! - 12)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: frames(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(width: bounds.width, subviews: subviews).frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }
}

struct WaterfallPage: View {
    var body: some View {
        ScrollView {
            WaterfallLayout {
                ForEach(waterfallHeights.indices, id: \.self) { Tile(number: $0, id: "fall").frame(height: waterfallHeights[$0]) }
            }
            .padding(16)
        }
        .navigationTitle("Waterfall")
        .navigationBarTitleDisplayMode(.inline)
    }
}
