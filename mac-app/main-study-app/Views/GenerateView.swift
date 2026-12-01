//File picker + form; navigates to ProcessingView on Generate
import SwiftUI
import UniformTypeIdentifiers

struct GenerateView: View {
    @State private var vm = GenerateViewModel()

    // GenerationConfig lives here as @State so we can bind directly to it without needing @Bindable
    @State private var config = GenerationConfig()

    @State private var showFilePicker = false
    @State private var navigateToProcessing = false

    @Environment(\.dismiss) private var dismiss

    private let languages: [(code: String, name: String)] = [
        ("id", "Indonesian"), ("en", "English"), ("zh", "Chinese"),
        ("ja", "Japanese"), ("ko", "Korean"), ("ar", "Arabic"),
        ("fr", "French"),    ("de", "German"),  ("es", "Spanish"),
        ("pt", "Portuguese"),("ru", "Russian"),  ("hi", "Hindi")
    ]

    var body: some View {
        NavigationStack {
            Form {
                pdfSection
                PageRangePicker(
                    pageStart: $config.pageStart,
                    pageEnd: $config.pageEnd,
                    maxPages: vm.pdfPageCount > 0 ? vm.pdfPageCount : 999
                )
                cardsPerPageSection
                languageSection
            }
            .formStyle(.grouped)
            .navigationTitle("New Deck")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Generate") {
                        vm.startGeneration(config: config)
                        navigateToProcessing = true
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.selectedFilename.isEmpty)
                }
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    vm.selectPDF(url: url)
                }
            }
            // When the PDF loads, clamp config to actual page range
            .onChange(of: vm.pdfPageCount) { _, count in
                guard count > 0 else { return }
                config.pageStart = 1
                config.pageEnd = min(10, count)
            }
            // Re-render the preview strip whenever either stepper moves
            .onChange(of: config.pageStart) { _, _ in
                vm.updateRangePreviews(start: config.pageStart, end: config.pageEnd)
            }
            .onChange(of: config.pageEnd) { _, _ in
                vm.updateRangePreviews(start: config.pageStart, end: config.pageEnd)
            }
            .navigationDestination(isPresented: $navigateToProcessing) {
                ProcessingView(vm: vm, onDismiss: { dismiss() })
            }
        }
        .frame(minWidth: 520, minHeight: 580)
    }

    // MARK: - Form Sections

    private var pdfSection: some View {
        Section("Source PDF") {
            // File picker row
            HStack {
                if vm.selectedFilename.isEmpty {
                    Label("No file selected", systemImage: "doc")
                        .foregroundStyle(.secondary)
                } else {
                    Label(vm.selectedFilename, systemImage: "doc.fill")
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if vm.pdfPageCount > 0 {
                        Text("(\(vm.pdfPageCount) pages)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button("Choose PDF…") { showFilePicker = true }
                    .buttonStyle(.bordered)
            }

            // Scrollable horizontal page-range preview strip
            // Only the strip scrolls — the rest of the form stays still
            if !vm.pageRangePreviews.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Pages \(config.pageStart)–\(config.pageEnd) preview" +
                         (vm.pageRangePreviews.count < (config.pageEnd - config.pageStart + 1)
                          ? " (showing first \(vm.pageRangePreviews.count))"
                          : ""))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ScrollView(.horizontal, showsIndicators: true) {
                        HStack(alignment: .top, spacing: 8) {
                            ForEach(vm.pageRangePreviews, id: \.page) { item in
                                VStack(spacing: 4) {
                                    Image(nsImage: item.image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 88, height: 124)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)

                                    Text("p.\(item.page)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                    }
                    // Fixed height so the strip never causes the Form to scroll
                    .frame(height: 158)
                    .background(Color.secondary.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var cardsPerPageSection: some View {
        Section("Cards per Page") {
            Picker("Cards per page", selection: $config.cardsPerPage) {
                Text("2 cards").tag(2)
                Text("3 cards").tag(3)
                Text("5 cards").tag(5)
            }
            .pickerStyle(.segmented)
        }
    }

    private var languageSection: some View {
        Section("Language") {
            Picker("Language", selection: $config.language) {
                ForEach(languages, id: \.code) { lang in
                    Text(lang.name).tag(lang.code)
                }
            }
        }
    }
}
