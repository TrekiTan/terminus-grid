import SwiftUI
import UIKit

/// Home Screen icon grid editor (iPhone 14 Pro / iOS 27.0.1, iPhone15,2 24A446).
struct IconGridView: View {
    @State private var rows: Int = 6
    @State private var cols: Int = 4
    @State private var running = false
    @State private var status: String = "idle"
    @State private var log: String = ""
    @State private var failed = false

    private var rowRange: ClosedRange<Int> { 4...10 }
    private var colRange: ClosedRange<Int> { 4...10 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Icon Grid")
                .font(.title2).bold()

            Stepper(value: $rows, in: rowRange) {
                Text("Rows: \(rows)")
            }
            Stepper(value: $cols, in: colRange) {
                Text("Columns: \(cols)")
            }

            Button(action: apply) {
                Text(running ? status : "Apply \(rows)×\(cols)")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(running)

            if !log.isEmpty {
                Button("Copy log") {
                    UIPasteboard.general.string = log
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
            }

            if !log.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading) {
                            Text(log)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Color.clear.frame(height: 1).id("logEnd")
                        }
                    }
                    .frame(maxHeight: 260)
                    .onChange(of: log) { _ in
                        proxy.scrollTo("logEnd", anchor: .bottom)
                    }
                }
            }
            Spacer()
        }
        .padding()
        .navigationTitle("Icon Grid")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func apply() {
        guard !running else { return }
        running = true
        status = "running..."
        failed = false
        log = ""
        UIApplication.shared.isIdleTimerDisabled = true
        IconGridRun(UInt32(rows), UInt32(cols),
                    { phase in
                        DispatchQueue.main.async {
                            switch phase {
                            case .failed:
                                failed = true
                                running = false
                                status = "failed"
                            case .done:
                                running = false
                                status = "done"
                            default:
                                break
                            }
                        }
                    },
                    { line in
                        DispatchQueue.main.async {
                            log += (line ?? "") + "\n"
                        }
                    })
    }
}
