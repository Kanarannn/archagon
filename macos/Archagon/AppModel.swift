import AppKit
import Combine
import Foundation

struct Project: Identifiable {
    let name: String
    let kind: String
    let url: URL
    var id: String { name }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var statuses: [String: Bool] = ["httpd": false, "mariadb": false]
    @Published var projects: [Project] = []
    @Published var projectRoot: URL
    @Published var message = "Ready"
    @Published var error: String?

    let services = ["httpd", "mariadb"]
    private let brew: String

    init() {
        let candidate = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"].first { FileManager.default.isExecutableFile(atPath: $0) } ?? "/opt/homebrew/bin/brew"
        brew = candidate
        let root = URL(fileURLWithPath: candidate).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("var/www")
        projectRoot = root
        refresh()
        refreshProjects()
    }

    func refresh() {
        for service in services {
            do {
                let result = try run(brew, ["services", "info", service, "--json"])
                let objects = (try? JSONSerialization.jsonObject(with: Data(result.utf8))) as? [[String: Any]] ?? []
                let status = objects.first?["status"] as? String ?? ""
                statuses[service] = status.localizedCaseInsensitiveContains("started")
            } catch {
                statuses[service] = false
                self.error = "Homebrew Services tidak tersedia. Pasang Homebrew dan Apache/MariaDB."
            }
        }
    }

    func service(_ name: String, action: String) {
        do {
            _ = try run(brew, ["services", action, name])
            message = "\(name) \(action) requested."
            error = nil
            refresh()
        } catch { self.error = error.localizedDescription }
    }

    func setAll(running: Bool) {
        for service in services { self.service(service, action: running ? "start" : "stop") }
    }

    func refreshProjects() {
        do {
            try FileManager.default.createDirectory(at: projectRoot, withIntermediateDirectories: true)
            projects = try FileManager.default.contentsOfDirectory(at: projectRoot, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
                .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
                .map { url in
                    let files = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
                    let kind = files.contains("artisan") ? "Laravel" : files.contains("wp-config.php") ? "WordPress" : files.contains("package.json") ? "Node.js" : files.contains("index.php") ? "PHP" : files.contains("index.html") ? "HTML" : "Unknown"
                    return Project(name: url.lastPathComponent, kind: kind, url: url)
                }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } catch { errorMessage(error) }
    }

    func createProject(name: String, kind: String) {
        guard name.range(of: #"^[a-z0-9][a-z0-9-]{0,49}$"#, options: .regularExpression) != nil else { error = "Use lowercase letters, numbers, or hyphens (up to 50 characters)."; return }
        let folder = projectRoot.appendingPathComponent(name, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            let file: (String, String)? = kind == "PHP" ? ("index.php", "<?php\n\n") : kind == "HTML" ? ("index.html", "<!doctype html>\n<html><head><meta charset=\"utf-8\"><title>New project</title></head><body></body></html>\n") : nil
            if let file { try file.1.write(to: folder.appendingPathComponent(file.0), atomically: true, encoding: .utf8) }
            refreshProjects()
        } catch { errorMessage(error) }
    }

    func open(_ project: Project, terminal: Bool = false) {
        if terminal {
            do { _ = try run("/usr/bin/open", ["-a", "Terminal", project.url.path]) }
            catch { errorMessage(error) }
        } else if !NSWorkspace.shared.open(project.url) { error = "Could not open project folder." }
    }

    func openProjectRoot(terminal: Bool = false) {
        if terminal {
            do { _ = try run("/usr/bin/open", ["-a", "Terminal", projectRoot.path]) }
            catch { errorMessage(error) }
        } else { NSWorkspace.shared.open(projectRoot) }
    }

    func openURL(_ value: String) { if let url = URL(string: value) { NSWorkspace.shared.open(url) } }

    func openConfig(_ kind: String) {
        let prefix = URL(fileURLWithPath: brew).deletingLastPathComponent().deletingLastPathComponent().path
        let candidates: [String: [String]] = [
            "Apache": ["\(prefix)/etc/httpd/httpd.conf", "\(prefix)/etc/httpd/\(kind)/httpd.conf"],
            "PHP": ["\(prefix)/etc/php.ini"],
            "MariaDB": ["\(prefix)/etc/my.cnf", "/etc/my.cnf"]
        ]
        guard let path = candidates[kind]?.first(where: { FileManager.default.fileExists(atPath: $0) }) else { error = "\(kind) configuration was not found. Install it with Homebrew first."; return }
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    private func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process(); process.executableURL = URL(fileURLWithPath: executable); process.arguments = arguments
        let output = Pipe(); process.standardOutput = output; process.standardError = output
        try process.run(); let data = output.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        guard process.terminationStatus == 0 else { throw NSError(domain: "Archagon", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: text.isEmpty ? "Command failed." : text]) }
        return text
    }

    private func errorMessage(_ error: Error) { self.error = error.localizedDescription }
}
