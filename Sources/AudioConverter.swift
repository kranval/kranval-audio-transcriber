import AVFoundation
import CoreMedia
import Foundation

/// Prepares media for ASR as mono, 16 kHz, signed 16-bit PCM WAV.
/// AVFoundation is the primary decoder; a bundled FFmpeg helper is used only
/// when the selected format is not supported by macOS media frameworks.
enum AudioConverterError: LocalizedError {
    case noAudioTrack
    case cannotAddOutput
    case cannotStart(String)
    case cannotRead(String)
    case emptyAudio
    case fileTooLarge
    case ffmpegFailed(String)
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAudioTrack:
            return "В выбранном файле не найдена аудиодорожка."
        case .cannotAddOutput:
            return "macOS не смогла подготовить аудиодорожку для чтения."
        case .cannotStart(let message):
            return "Не удалось открыть аудио: \(message)"
        case .cannotRead(let message):
            return "Не удалось декодировать аудио: \(message)"
        case .emptyAudio:
            return "В аудиофайле нет данных для распознавания."
        case .fileTooLarge:
            return "Файл слишком большой для WAV-контейнера (более 4 ГБ)."
        case .ffmpegFailed(let message):
            return "Не удалось декодировать файл встроенным медиадвижком: \(message)"
        case .writeFailed(let message):
            return "Не удалось подготовить временный аудиофайл: \(message)"
        }
    }
}

enum AudioConverter {
    static let sampleRate = 16_000
    static let channels: UInt16 = 1
    static let bitsPerSample: UInt16 = 16

    static func convertToWav(
        input: URL,
        output: URL,
        onReaderCreated: ((AVAssetReader) -> Void)? = nil,
        onProgress: ((Double) -> Void)? = nil
    ) throws {
        let asset = AVURLAsset(url: input, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        guard let track = asset.tracks(withMediaType: .audio).first else {
            throw AudioConverterError.noAudioTrack
        }

        let reader: AVAssetReader
        do {
            reader = try AVAssetReader(asset: asset)
        } catch {
            throw AudioConverterError.cannotStart(error.localizedDescription)
        }

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: Int(channels),
            AVLinearPCMBitDepthKey: Int(bitsPerSample),
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        let trackOutput = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
        trackOutput.alwaysCopiesSampleData = false

        guard reader.canAdd(trackOutput) else {
            throw AudioConverterError.cannotAddOutput
        }
        reader.add(trackOutput)
        onReaderCreated?(reader)

        guard reader.startReading() else {
            throw AudioConverterError.cannotStart(reader.error?.localizedDescription ?? "неизвестная ошибка")
        }

        let fileManager = FileManager.default
        try fileManager.createDirectory(
            at: output.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard fileManager.createFile(atPath: output.path, contents: wavHeader(dataBytes: 0)) else {
            throw AudioConverterError.writeFailed("не удалось создать файл")
        }

        let handle: FileHandle
        do {
            handle = try FileHandle(forWritingTo: output)
            try handle.seekToEnd()
        } catch {
            throw AudioConverterError.writeFailed(error.localizedDescription)
        }
        defer { try? handle.close() }

        var totalBytes: UInt64 = 0
        let duration = CMTimeGetSeconds(asset.duration)
        do {
            while let sampleBuffer = trackOutput.copyNextSampleBuffer() {
                if reader.status == .cancelled {
                    throw CancellationError()
                }

                guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else {
                    continue
                }
                let length = CMBlockBufferGetDataLength(blockBuffer)
                guard length > 0 else { continue }

                var pcmBytes = [UInt8](repeating: 0, count: length)
                let status = pcmBytes.withUnsafeMutableBytes { destination in
                    CMBlockBufferCopyDataBytes(
                        blockBuffer,
                        atOffset: 0,
                        dataLength: length,
                        destination: destination.baseAddress!
                    )
                }
                guard status == noErr else {
                    throw AudioConverterError.cannotRead("ошибка чтения аудиобуфера (\(status))")
                }

                try handle.write(contentsOf: Data(pcmBytes))
                totalBytes += UInt64(length)
                if totalBytes > UInt64(UInt32.max - 36) {
                    throw AudioConverterError.fileTooLarge
                }

                if duration.isFinite, duration > 0 {
                    let current = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
                    onProgress?(min(0.99, max(0, current / duration)))
                }
            }
        } catch {
            reader.cancelReading()
            try? fileManager.removeItem(at: output)
            if error is CancellationError { throw error }
            if let error = error as? AudioConverterError { throw error }
            throw AudioConverterError.cannotRead(error.localizedDescription)
        }

        if reader.status == .failed {
            try? fileManager.removeItem(at: output)
            throw AudioConverterError.cannotRead(reader.error?.localizedDescription ?? "неизвестная ошибка")
        }
        if reader.status == .cancelled {
            try? fileManager.removeItem(at: output)
            throw CancellationError()
        }
        guard totalBytes > 0 else {
            try? fileManager.removeItem(at: output)
            throw AudioConverterError.emptyAudio
        }

        do {
            try handle.seek(toOffset: 0)
            try handle.write(contentsOf: wavHeader(dataBytes: UInt32(totalBytes)))
        } catch {
            try? fileManager.removeItem(at: output)
            throw AudioConverterError.writeFailed(error.localizedDescription)
        }
        onProgress?(1)
    }

    /// Fallback decoder for media formats that AVFoundation cannot read.
    /// FFmpeg is shipped inside the app; no user-installed executable is used.
    static func convertWithFFmpeg(
        input: URL,
        output: URL,
        executable: URL,
        session: AudioPreparationSession
    ) throws {
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            throw AudioConverterError.ffmpegFailed("в приложении отсутствует FFmpeg")
        }
        if session.isCancelled { throw CancellationError() }

        try FileManager.default.createDirectory(
            at: output.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? FileManager.default.removeItem(at: output)

        let logURL = output.appendingPathExtension("ffmpeg.log")
        guard FileManager.default.createFile(atPath: logURL.path, contents: nil) else {
            throw AudioConverterError.writeFailed("не удалось создать журнал декодирования")
        }
        let errorHandle: FileHandle
        do {
            errorHandle = try FileHandle(forWritingTo: logURL)
        } catch {
            try? FileManager.default.removeItem(at: logURL)
            throw AudioConverterError.writeFailed(error.localizedDescription)
        }
        defer {
            try? errorHandle.close()
            try? FileManager.default.removeItem(at: logURL)
        }

        let process = Process()
        process.executableURL = executable
        process.arguments = [
            "-hide_banner",
            "-nostdin",
            "-loglevel", "error",
            "-protocol_whitelist", "file,crypto,data",
            "-y",
            "-i", input.path,
            "-map", "0:a:0",
            "-vn",
            "-ac", "1",
            "-ar", String(sampleRate),
            "-c:a", "pcm_s16le",
            "-f", "wav",
            output.path
        ]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorHandle

        do {
            try process.run()
        } catch {
            throw AudioConverterError.ffmpegFailed(error.localizedDescription)
        }
        session.attach(process)
        process.waitUntilExit()
        try? errorHandle.synchronize()
        try? errorHandle.close()

        if session.isCancelled {
            try? FileManager.default.removeItem(at: output)
            throw CancellationError()
        }

        guard process.terminationStatus == 0 else {
            let details = (try? String(contentsOf: logURL, encoding: .utf8))?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            try? FileManager.default.removeItem(at: output)
            let reason = details.isEmpty ? "код завершения \(process.terminationStatus)" : String(details.suffix(600))
            throw AudioConverterError.ffmpegFailed(reason)
        }
        let attributes = try? FileManager.default.attributesOfItem(atPath: output.path)
        guard let size = attributes?[.size] as? NSNumber, size.intValue > 44 else {
            try? FileManager.default.removeItem(at: output)
            throw AudioConverterError.emptyAudio
        }
    }

    private static func wavHeader(dataBytes: UInt32) -> Data {
        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        data.appendLE(dataBytes + 36)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        data.appendLE(UInt32(16))
        data.appendLE(UInt16(1))
        data.appendLE(channels)
        data.appendLE(UInt32(sampleRate))
        data.appendLE(UInt32(sampleRate) * UInt32(channels) * UInt32(bitsPerSample) / 8)
        data.appendLE(channels * bitsPerSample / 8)
        data.appendLE(bitsPerSample)
        data.append(contentsOf: Array("data".utf8))
        data.appendLE(dataBytes)
        return data
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}

/// Shared cancellation handle for a media preparation job running off the main thread.
final class AudioPreparationSession: @unchecked Sendable {
    private let lock = NSLock()
    private var reader: AVAssetReader?
    private var process: Process?
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    func attach(_ newReader: AVAssetReader) {
        lock.lock()
        let shouldCancel = cancelled
        if !shouldCancel { reader = newReader }
        lock.unlock()
        if shouldCancel { newReader.cancelReading() }
    }

    func attach(_ newProcess: Process) {
        lock.lock()
        let shouldCancel = cancelled
        if !shouldCancel { process = newProcess }
        lock.unlock()
        if shouldCancel, newProcess.isRunning { newProcess.terminate() }
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let activeReader = reader
        let activeProcess = process
        lock.unlock()
        activeReader?.cancelReading()
        if let activeProcess, activeProcess.isRunning { activeProcess.terminate() }
    }
}
