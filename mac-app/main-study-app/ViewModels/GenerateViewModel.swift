//Manages the upload → poll → fetch flow; holds state enum the views react to
import Foundation
import Observation
import PDFKit     // Apple's built-in framework — no extra dependency needed
import AppKit     // for NSImage (macOS only)

// The states the generation flow can be in.
// ProcessingView reads this to decide what to show and when to navigate forward.
enum GenerateState: Equatable {
    case idle
    case uploading               // PDF is being sent to the backend
    case processing              // Backend is running Qwen3-VL page by page
    case done                    // Deck is ready in `deck`
    case error(String)           // Something went wrong — message shown to user
}

@Observable
class GenerateViewModel {
    // Form state (bound to GenerateView controls)
    var selectedPDFURL: URL?
    var selectedFilename: String = ""

    // PDF metadata — populated when user picks a file
    var pdfPageCount: Int = 0
    /// Thumbnails for all pages in the current start…end range (max 20).
    /// Each tuple is (1-indexed page number, thumbnail image).
    var pageRangePreviews: [(page: Int, image: NSImage)] = []

    // Generation state
    var taskId: String?
    var progress: GenerationProgress?
    var deck: Deck?
    var state: GenerateState = .idle

    // Cached PDF data so we don't re-read the file on upload
    private var cachedPDFData: Data? = nil
    private var pdfDocument: PDFDocument? = nil

    // Holds the background polling loop so we can cancel it
    private var pollingTask: Task<Void, Never>?

    // MARK: - PDF Selection

    /// Called when the user picks a file from the .fileImporter sheet.
    /// Reads the PDF into memory immediately so:
    ///   (a) we get the page count to clamp the stepper
    ///   (b) we can render thumbnails without needing the security scope later
    ///   (c) startGeneration can reuse cached bytes without re-reading the file
    func selectPDF(url: URL) {
        // Temporarily open security scope to read the file
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url) else { return }

        cachedPDFData = data
        selectedPDFURL = url
        selectedFilename = url.lastPathComponent

        // Load PDF into memory from bytes — PDFKit won't need file access after this
        if let doc = PDFDocument(data: data) {
            pdfDocument = doc
            pdfPageCount = doc.pageCount
            updateRangePreviews(start: 1, end: min(10, doc.pageCount))
        }
    }

    /// Renders thumbnails for every page from `start` to `end` (1-indexed).
    /// Capped at 20 pages so it never gets too slow.
    /// Called whenever pageStart or pageEnd changes in GenerateView.
    func updateRangePreviews(start: Int, end: Int) {
        guard let doc = pdfDocument, pdfPageCount > 0 else { return }
        let s = max(1, min(start, pdfPageCount))
        let e = max(s, min(end,   pdfPageCount))
        let count = min(e - s + 1, 20)          // cap at 20 preview thumbnails

        pageRangePreviews = (0..<count).compactMap { offset in
            let pageNumber = s + offset
            guard let pdfPage = doc.page(at: pageNumber - 1) else { return nil }
            let thumb = pdfPage.thumbnail(
                of: CGSize(width: 100, height: 140),
                for: .mediaBox
            )
            return (page: pageNumber, image: thumb)
        }
    }

    // MARK: - Start Generation

    func startGeneration(config: GenerationConfig) {
        guard let pdfData = cachedPDFData else { return }
        state = .uploading

        Task {
            do {
                let tid = try await APIService.shared.generateFlashcards(
                    pdfData: pdfData,
                    filename: selectedFilename,
                    config: config
                )

                taskId = tid
                state = .processing
                startPolling(taskId: tid)

            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Polling

    /// Calls /progress every 2 seconds until status is "done" or "error".
    private func startPolling(taskId: String) {
        pollingTask?.cancel()
        pollingTask = Task {
            while !Task.isCancelled {
                do {
                    let p = try await APIService.shared.pollProgress(taskId: taskId)
                    progress = p

                    switch p.status {
                    case "done":
                        let d = try await APIService.shared.fetchDeck(taskId: taskId)
                        deck = d
                        state = .done
                        return
                    case "error":
                        state = .error(p.error_message ?? "Unknown error from backend")
                        return
                    default:
                        break // still "pending" or "processing" — keep polling
                    }
                } catch {
                    // Transient network error — keep trying rather than failing the user
                }

                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    // MARK: - Cancel

    func cancelGeneration() {
        pollingTask?.cancel()
        state = .idle
        progress = nil
        taskId = nil
    }
}
