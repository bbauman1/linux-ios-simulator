import SwiftUI

/// What is behind a list's last row: lists with one row over orange.
struct ListBehindPage: View {
    private func rows(_ name: String) -> some View { List { Text(name) }.frame(height: 110) }
    var body: some View {
        VStack(spacing: 8) {
            rows("plain, background").listStyle(.plain).background(.orange)
            ZStack { Color.orange; rows("plain, in front").listStyle(.plain) }.frame(height: 110)
            rows("plain, hidden").listStyle(.plain).scrollContentBackground(.hidden).background(.orange)
            rows("grouped, background").listStyle(.insetGrouped).background(.orange)
            List { Text("plain, row").listRowBackground(Color.green) }.listStyle(.plain).frame(height: 110).background(.orange)
            List {}.listStyle(.plain).frame(height: 40).background(.orange)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
