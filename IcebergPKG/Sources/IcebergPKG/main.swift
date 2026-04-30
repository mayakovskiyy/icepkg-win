import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@available(macOS 10.15, *)
struct Downloader {
    
    static func githubURL(_ urlString: String) -> URL? {
        let rawString = urlString
            .replacingOccurrences(of: "github.com", with: "raw.githubusercontent.com")
            .replacingOccurrences(of: "/blob/", with: "/")
        return URL(string: rawString)
    }

    static func download(url: URL, to directory: String) async throws {
        print("Status: Downloading \(url.absoluteString)...")
        
        let data: Data = try await withCheckedThrowingContinuation { continuation in
            let task = URLSession.shared.dataTask(with: url) { data, response, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                    continuation.resume(throwing: NSError(domain: "DownloadError", code: code))
                    return
                }
                if let data = data {
                    continuation.resume(returning: data)
                } else {
                    continuation.resume(throwing: NSError(domain: "NoData", code: -1))
                }
            }
            task.resume()
        }

        let fileName = url.lastPathComponent
        let fullPath = (directory as NSString).appendingPathComponent(fileName)

        try data.write(to: URL(fileURLWithPath: fullPath), options: .atomic)
        print("Success: File saved to \(fullPath)")
    }
}

if #available(macOS 10.15, *) {
    print("IcePKG v0.1 (Unstable Windows build)")
    print("---------------------------------------")

    while true {
        print("\nEnter GitHub file URL (or 'exit'):")
        print("> ", terminator: "")
        
        guard let linkInput = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !linkInput.isEmpty else { continue }
        if linkInput.lowercased() == "exit" { break }

        print("\nEnter destination directory (leave empty for current directory):")
        print("> ", terminator: "")
        let pathInput = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let saveDir = pathInput.isEmpty ? FileManager.default.currentDirectoryPath : pathInput

        guard let targetURL = Downloader.githubURL(linkInput) else {
            print("Error: Invalid URL format.")
            continue
        }

        do {
            try await Downloader.download(url: targetURL, to: saveDir)
        } catch {
            print("Error: Download failed. \(error.localizedDescription)")
            print("Verify the URL and ensure the destination directory exists.")
        }
    }
} else {
    print("Error: OS version not supported.")
}
