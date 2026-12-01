// Page range: type a page or nudge it with the stepper; end is kept within start…last page.
import SwiftUI

struct PageRangePicker: View {
    @Binding var pageStart: Int
    @Binding var pageEnd: Int
    var maxPages: Int = 999     // clamped to real PDF page count once a file is selected

    private var upperBound: Int { max(1, maxPages) }
    private var count: Int { max(pageEnd - pageStart + 1, 0) }

    var body: some View {
        Section("Page Range") {
            row("Start page", $pageStart, 1...upperBound)
            row("End page", $pageEnd, pageStart...upperBound)
            Text("\(count) page(s) of \(maxPages) · about \(max(1, count * 7 / 60)) min to generate (≈7 s per page). Chat always covers the whole book.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onChange(of: pageStart) {
            pageStart = min(max(pageStart, 1), upperBound)
            if pageEnd < pageStart { pageEnd = pageStart }
        }
        .onChange(of: pageEnd) { pageEnd = min(max(pageEnd, pageStart), upperBound) }
    }

    private func row(_ label: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        LabeledContent(label) {
            HStack(spacing: 6) {
                TextField(label, value: value, format: .number)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(width: 64)
                Stepper(label, value: value, in: range).labelsHidden()
            }
        }
    }
}
