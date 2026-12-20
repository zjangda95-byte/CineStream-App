import Foundation

struct StreamItem: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let url: URL
}

@MainActor
class StreamParser: ObservableObject {
    @Published var streams: [StreamItem] = []
    @Published var isLoading = false
    @Published var statusMessage = "Ready to load streams"

    func loadFromPortal(urlString: String) async {
        guard let url = URL(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            statusMessage = "Invalid URL format."
            return
        }

        // If the user pasted a direct media stream (.m3u8 or .mp4), add it immediately
        let lower = url.absoluteString.lowercased()
        if lower.contains(".m3u8") || lower.contains(".mp4") || lower.contains(".mov") {
            let item = StreamItem(title: url.lastPathComponent, url: url)
            if !streams.contains(where: { $0.url == url }) {
                streams.insert(item, at: 0)
            }
            statusMessage = "Direct stream added."
            return
        }

        isLoading = true
        statusMessage = "Scanning \(url.host ?? "site") for media streams..."

        do {
            var request = URLRequest(url: url)
            request.setValue("Mozilla/5.0 (AppleTV; tvOS 17.0) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: request)
            let html = String(data: data, encoding: .utf8) ?? ""

            let foundURLs = extractMediaLinks(from: html, baseURL: url)
            if foundURLs.isEmpty {
                statusMessage = "No direct .m3u8/.mp4 streams exposed on main page. Paste a direct stream link below."
            } else {
                self.streams = foundURLs
                statusMessage = "Found \(foundURLs.count) stream(s)."
            }
        } catch {
            statusMessage = "Network error: \(error.localizedDescription)"
        }

        isLoading = false
    }

    private func extractMediaLinks(from html: String, baseURL: URL) -> [StreamItem] {
        let pattern = #"https?://[^\s"'<>]+?\.(?:m3u8|mp4)(?:\?[^\s"'<>]*)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return []
        }

        let range = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, options: [], range: range)

        var results: [StreamItem] = []
        var seen = Set<String>()

        for (index, match) in matches.enumerated() {
            if let matchRange = Range(match.range, in: html) {
                let rawLink = String(html[matchRange])
                if !seen.contains(rawLink), let validURL = URL(string: rawLink) {
                    seen.insert(rawLink)
                    let name = validURL.lastPathComponent.isEmpty ? "Stream \(index + 1)" : validURL.lastPathComponent
                    results.append(StreamItem(title: name, url: validURL))
                }
            }
        }
        return results
    }
}
