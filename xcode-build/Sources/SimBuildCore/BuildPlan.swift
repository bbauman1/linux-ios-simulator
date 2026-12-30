import Foundation

/// One command. Everything it reads and writes is listed, so that any build tool can run the plan.
public struct BuildTask: Codable, Sendable {
    public var description: String
    public var command: [String]
    public var inputs: [String]
    public var outputs: [String]
    /// Makefile-style list of headers, written by the command.
    public var dependencyFile: String?
    /// Run every time.
    public var always = false
}

public struct BuiltProduct: Codable, Sendable {
    public var target: String
    public var kind: ProductKind
    /// The app, framework or library.
    public var path: String
    public var executable: String?
    public var infoPlist: String?
    public var bundleIdentifier: String
    public var moduleName: String
    /// The app whose code these unit tests use, or that these UI tests start.
    public var hostApp: String?
    /// An extension with widgets, which can be run by itself.
    public var isForWidgets: Bool?
}

public struct BuildPlan: Codable, Sendable {
    public var version = 1
    public var configuration: String
    public var productsDirectory: String
    public var tasks: [BuildTask] = []
    public var products: [BuiltProduct] = []
    /// The targets that were asked for. The products are also of the ones that those need.
    public var roots: [String]? = nil
    public var diagnostics: [Diagnostic] = []

    public init(configuration: String, productsDirectory: String) {
        self.configuration = configuration
        self.productsDirectory = productsDirectory
    }

    /// The apps to choose from when one is to be started.
    public var startingApps: [BuiltProduct] {
        let apps = products.filter { $0.kind == .application }, asked = apps.filter { roots?.contains($0.target) == true }
        return asked.isEmpty ? apps : asked
    }

    public func ninjaFile() -> String {
        func path(_ text: String) -> String {
            text.replacingOccurrences(of: "$", with: "$$").replacingOccurrences(of: " ", with: "$ ")
                .replacingOccurrences(of: ":", with: "$:").replacingOccurrences(of: "|", with: "${bar}")
        }
        func value(_ text: String) -> String {
            text.replacingOccurrences(of: "$", with: "$$").replacingOccurrences(of: "\n", with: " ")
        }
        var text = """
        # Written by simbuild. Run it again after changing the project.
        ninja_required_version = 1.8
        bar = |
        rule run
          command = $cmd
          description = $desc
          restat = 1
        rule compile
          command = $cmd
          description = $desc
          depfile = $dep
          deps = gcc
        build always: phony

        """
        for task in tasks {
            text += "build " + task.outputs.map(path).joined(separator: " ")
            text += ": " + (task.dependencyFile == nil ? "run" : "compile")
            text += " " + task.inputs.map(path).joined(separator: " ")
            if task.always { text += " always" }
            text += "\n  cmd = " + value(task.command.map(shellQuote).joined(separator: " "))
            text += "\n  desc = " + value(task.description) + "\n"
            if let file = task.dependencyFile { text += "  dep = " + value(file) + "\n" }
        }
        return text
    }
}
