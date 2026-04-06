#!/usr/bin/env swift

import AVFoundation
import Foundation

let defaultURL = "https://www.youtube.com/watch?v=qRrElw4TSB4"

struct Config {
    var clapThreshold: Float = 0.55
    var rmsThreshold: Float = 0.08
    var cooldown: TimeInterval = 8.0
    var codexApp = "Codex"
    var cursorApp = "Cursor"
    var browserApp = "Google Chrome"
    var url = defaultURL
}

func parseArgs() -> Config {
    var config = Config()
    var index = 1
    let args = CommandLine.arguments

    while index < args.count {
        let arg = args[index]
        let next = index + 1 < args.count ? args[index + 1] : nil

        switch arg {
        case "--clap-threshold":
            if let value = next, let parsed = Float(value) {
                config.clapThreshold = parsed
                index += 1
            }
        case "--rms-threshold":
            if let value = next, let parsed = Float(value) {
                config.rmsThreshold = parsed
                index += 1
            }
        case "--cooldown":
            if let value = next, let parsed = Double(value) {
                config.cooldown = parsed
                index += 1
            }
        case "--codex-app":
            if let value = next {
                config.codexApp = value
                index += 1
            }
        case "--cursor-app":
            if let value = next {
                config.cursorApp = value
                index += 1
            }
        case "--browser-app":
            if let value = next {
                config.browserApp = value
                index += 1
            }
        case "--url":
            if let value = next {
                config.url = value
                index += 1
            }
        case "--help", "-h":
            print("""
            Usage: clap_launch.swift [options]
              --clap-threshold <float>
              --rms-threshold <float>
              --cooldown <seconds>
              --codex-app <name>
              --cursor-app <name>
              --browser-app <name>
              --url <url>
            """)
            exit(0)
        default:
            break
        }

        index += 1
    }

    return config
}

func runCommand(_ launchPath: String, _ arguments: [String]) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: launchPath)
    process.arguments = arguments
    try? process.run()
}

func openApp(_ name: String) {
    runCommand("/usr/bin/open", ["-a", name])
}

func openTarget(_ value: String) {
    runCommand("/usr/bin/open", [value])
}

func runLayout(codexApp: String, cursorApp: String, browserApp: String) {
    let scriptPath = URL(fileURLWithPath: CommandLine.arguments[0])
        .deletingLastPathComponent()
        .appendingPathComponent("layout_windows.js")
        .path
    runCommand("/usr/bin/osascript", ["-l", "JavaScript", scriptPath, codexApp, cursorApp, browserApp])
}

func openMacOSSettings() {
    openTarget("x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")
    openTarget("/System/Applications/Utilities/Audio MIDI Setup.app")
}

let config = parseArgs()
let permission = DispatchSemaphore(value: 0)
var hasPermission = false

AVCaptureDevice.requestAccess(for: .audio) { granted in
    hasPermission = granted
    permission.signal()
}
permission.wait()

if !hasPermission {
    fputs("Microphone permission denied. Opening settings.\n", stderr)
    openMacOSSettings()
    exit(1)
}

let audioEngine = AVAudioEngine()
let inputNode = audioEngine.inputNode
let inputFormat = inputNode.inputFormat(forBus: 0)

if inputFormat.channelCount == 0 {
    fputs("No audio input available. Opening settings.\n", stderr)
    openMacOSSettings()
    exit(1)
}

print("clap launcher armed")
print(
    String(
        format: "thresholds: peak>=%.2f rms>=%.2f cooldown=%.1fs",
        config.clapThreshold,
        config.rmsThreshold,
        config.cooldown
    )
)
print("press Ctrl+C to stop")

var lastTrigger = Date.distantPast
let launchQueue = DispatchQueue(label: "clap.launch.actions")

inputNode.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) { buffer, _ in
    guard let channelData = buffer.floatChannelData?[0] else {
        return
    }

    let frameCount = Int(buffer.frameLength)
    if frameCount == 0 {
        return
    }

    var peak: Float = 0
    var sumSquares: Float = 0

    for i in 0..<frameCount {
        let sample = abs(channelData[i])
        if sample > peak {
            peak = sample
        }
        sumSquares += sample * sample
    }

    let rms = sqrt(sumSquares / Float(frameCount))
    let now = Date()
    if now.timeIntervalSince(lastTrigger) < config.cooldown {
        return
    }

    if peak >= config.clapThreshold && rms >= config.rmsThreshold {
        lastTrigger = now
        launchQueue.async {
            print("clap detected: opening Codex, Cursor, and browser")
            openApp(config.codexApp)
            openApp(config.cursorApp)
            openApp(config.browserApp)
            openTarget(config.url)
            Thread.sleep(forTimeInterval: 2.0)
            runLayout(codexApp: config.codexApp, cursorApp: config.cursorApp, browserApp: config.browserApp)
        }
    }
}

do {
    try audioEngine.start()
} catch {
    fputs("Failed to start audio engine: \(error)\n", stderr)
    openMacOSSettings()
    exit(1)
}

RunLoop.main.run()
