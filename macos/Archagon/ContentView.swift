import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showingProjects = false
    @State private var showingNewProject = false
    @State private var projectName = ""
    @State private var projectKind = "Blank"
    @State private var search = ""
    private var runningCount: Int { model.statuses.values.filter { $0 }.count }

    var body: some View {
        NavigationSplitView {
            List {
                Button { showingProjects = false } label: { Label("Dashboard", systemImage: "square.grid.2x2") }
                Button { showingProjects = true; model.refreshProjects() } label: { Label("Projects", systemImage: "folder") }
            }
            .navigationTitle("Archagon")
            .listStyle(.sidebar)
        } detail: {
            Group {
                if showingProjects { projectsView } else { dashboard }
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Refresh", systemImage: "arrow.clockwise") { model.refresh(); model.refreshProjects() } }
            }
        }
        .alert("Archagon", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("OK", role: .cancel) { model.error = nil }
        } message: { Text(model.error ?? "") }
        .sheet(isPresented: $showingNewProject) {
            VStack(alignment: .leading, spacing: 16) {
                Text("New Project").font(.title2.bold())
                TextField("Project name", text: $projectName)
                Picker("Starter", selection: $projectKind) { Text("Blank folder").tag("Blank"); Text("PHP").tag("PHP"); Text("HTML").tag("HTML") }
                HStack { Spacer(); Button("Cancel") { showingNewProject = false }; Button("Create") { model.createProject(name: projectName, kind: projectKind); showingNewProject = false; projectName = "" }.keyboardShortcut(.defaultAction) }
            }.padding(24).frame(width: 360)
        }
    }

    private var dashboard: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Local services").font(.largeTitle.bold())
            HStack {
                Label("\(runningCount) of 2 running", systemImage: runningCount == 2 ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(runningCount == 2 ? .green : .secondary)
                Spacer()
                Button("Start All") { model.setAll(running: true) }.buttonStyle(.borderedProminent)
                Button("Stop All") { model.setAll(running: false) }.buttonStyle(.bordered)
            }
            ForEach(model.services, id: \.self) { service in
                HStack(spacing: 14) {
                    Image(systemName: service == "httpd" ? "globe" : "cylinder.split.1x2").font(.title2).frame(width: 36)
                    VStack(alignment: .leading) { Text(service == "httpd" ? "Apache" : "MariaDB").font(.headline); Text(model.statuses[service] == true ? "Running" : "Stopped").foregroundStyle(model.statuses[service] == true ? .green : .secondary) }
                    Spacer()
                    Button(model.statuses[service] == true ? "Stop" : "Start") { model.service(service, action: model.statuses[service] == true ? "stop" : "start") }
                    Button("Reload") { model.service(service, action: "restart") }
                }.padding(16).background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
            }
            GroupBox("Quick actions") {
                HStack { action("localhost", "globe", "http://localhost"); action("phpMyAdmin", "tablecells", "http://localhost/phpmyadmin"); action("Web folder", "folder", "folder"); action("Terminal", "terminal", "terminal") }
                    .padding(.top, 8)
            }
            GroupBox("Configuration") { HStack { ForEach(["Apache", "PHP", "MariaDB"], id: \.self) { name in Button(name) { model.openConfig(name) } }; Spacer() }.padding(.top, 8) }
            Spacer()
            Text("Services are managed through Homebrew. Install with: brew install httpd mariadb").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func action(_ title: String, _ icon: String, _ target: String) -> some View {
        Button { if target == "terminal" { model.openProjectRoot(terminal: true) } else if target == "folder" { model.openProjectRoot() } else { model.openURL(target) } } label: { Label(title, systemImage: icon).frame(maxWidth: .infinity) }.buttonStyle(.bordered)
    }

    private var projectsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack { Text("Projects").font(.largeTitle.bold()); Spacer(); Button("New Project", systemImage: "plus") { showingNewProject = true } }
            Text(model.projectRoot.path).font(.caption.monospaced()).foregroundStyle(.secondary)
            TextField("Search projects", text: $search).textFieldStyle(.roundedBorder)
            if model.projects.filter({ $0.name.localizedCaseInsensitiveContains(search) }).isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "folder").font(.largeTitle).foregroundStyle(.secondary)
                    Text("No projects found").font(.headline)
                    Text("Create a project or add a folder to \(model.projectRoot.path).")
                        .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(model.projects.filter { $0.name.localizedCaseInsensitiveContains(search) }) { project in
                    HStack {
                        Image(systemName: "folder.fill").foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading) { Text(project.name).font(.headline); Text(project.kind + " · " + project.url.path).font(.caption).foregroundStyle(.secondary) }
                        Spacer()
                        Button("Open") { model.open(project) }
                        Button("Terminal") { model.open(project, terminal: true) }
                    }.padding(.vertical, 4)
                }.listStyle(.inset)
            }
        }
    }
}
