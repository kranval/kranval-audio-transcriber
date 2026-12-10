import SwiftUI
import AppKit
import UniformTypeIdentifiers
import AVFoundation

@main
struct KranvalApp: App {
    var body: some Scene {
        WindowGroup {
            MainView().frame(minWidth: 840, minHeight: 660)
        }
    }
}

struct MainView: View {
    @State private var selectedFile: URL?
    @State private var model = "whisper-medium"
    @State private var language = "auto"
    @State private var status = "Добавь аудио- или видеофайл, выбери модель и нажми «Распознать»"
    @State private var transcript = ""
    @State private var running = false
    @State private var downloadingModel = false
    @State private var checkingModels = false
    @State private var cancelledByUser = false
    @State private var downloadProgress = 0.0
    @State private var downloadDetail = ""
    @State private var modelAvailability: [String: Bool] = [:]
    @State private var progress = 0.0
    @State private var progressDetail = ""
    @State private var process: Process?
    @State private var audioPreparation: AudioPreparationSession?
    @State private var preparingAudio = false
    @State private var statusProcess: Process?
    @State private var outputURL: URL?
    @State private var showImporter = false
    @State private var errorText: String?
    @State private var isDropTargeted = false

    // Bundled support scripts are preferred in release builds. The Application Support
    // fallback keeps development builds and older installations compatible.
    private let appSupport = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/kranval")

    private var runtimeDirectory: URL {
        if let resources = Bundle.main.resourceURL {
            let bundled = resources.appendingPathComponent("kranval-audio-support", isDirectory: true)
            if FileManager.default.fileExists(atPath: bundled.appendingPathComponent("backend.py").path) {
                return bundled
            }
        }
        return appSupport
    }

    private var embeddedPythonRoot: URL {
        let resources = Bundle.main.resourceURL
            ?? Bundle.main.bundleURL.appendingPathComponent("Contents/Resources", isDirectory: true)
        return resources.appendingPathComponent("embedded-python", isDirectory: true)
    }

    private var pythonExecutable: URL? {
        let bundled = embeddedPythonRoot.appendingPathComponent("bin/python3.12")
        return FileManager.default.isExecutableFile(atPath: bundled.path) ? bundled : nil
    }

    private var ffmpegExecutable: URL {
        Bundle.main.bundleURL
            .appendingPathComponent("Contents/Helpers/ffmpeg", isDirectory: false)
    }

    private func pythonEnvironment() -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PYTHONNOUSERSITE"] = "1"
        environment["PYTHONDONTWRITEBYTECODE"] = "1"
        if FileManager.default.isExecutableFile(atPath: embeddedPythonRoot.appendingPathComponent("bin/python3.12").path) {
            environment["PYTHONPATH"] = embeddedPythonRoot.appendingPathComponent("site-packages", isDirectory: true).path
        }
        let bundledBin = embeddedPythonRoot.appendingPathComponent("bin").path
        let existingPath = environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        environment["PATH"] = "\(bundledBin):\(existingPath)"
        return environment
    }

    private var modelDescription: String {
        switch model {
        case "qwen06":
            return "Быстрая мультиязычная модель · около 1,2 ГБ RAM"
        case "qwen17":
            return "Более высокая точность · около 3,4 ГБ RAM · на Mac с 8 ГБ возможен swap"
        case "whisper-medium":
            return "Хороший баланс скорости и точности · около 1,4 ГБ на диске"
        case "whisper-large":
            return "Whisper Large-v3 · около 2,9 ГБ на диске"
        case "whisper-turbo":
            return "Быстрая модель Whisper Large-v3 Turbo"
        default:
            return "Компактная мультиязычная модель для первого запуска"
        }
    }

    var body: some View {
        GeometryReader { _ in
            VStack(spacing: 0) {
                header
                Divider()

                VStack(alignment: .leading, spacing: 14) {
                    uploadArea
                    selectors
                    actions
                    progressPanel

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Результат").font(.headline)
                            Spacer()
                            if !transcript.isEmpty {
                                Text("Можно редактировать")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        TextEditor(text: $transcript)
                            .font(.system(size: 14))
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .background(Color(nsColor: .textBackgroundColor))
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                            .overlay {
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(Color.secondary.opacity(0.22), lineWidth: 1)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .layoutPriority(1)
                            .accessibilityLabel("Текст распознавания")
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .layoutPriority(1)
                }
                .padding(18)
                .frame(maxWidth: 1500, maxHeight: .infinity, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()
                footer
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: supportedMediaTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { setSelectedFile(url) }
            case .failure(let error):
                errorText = error.localizedDescription
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                DispatchQueue.main.async {
                    if let url { setSelectedFile(url) }
                }
            }
            return true
        }
        .onAppear { refreshModelStatuses() }
        .alert(
            "Ошибка",
            isPresented: Binding(
                get: { errorText != nil },
                set: { if !$0 { errorText = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 42, height: 42)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 3) {
                Text("kranval audio")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("Локальная расшифровка аудио и видео")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
            }
            Spacer(minLength: 12)
            Label("Работает офлайн", systemImage: "lock.shield")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 13)
    }

    private var supportedMediaTypes: [UTType] {
        let extendedTypes = ["flac", "ogg", "opus", "mkv", "avi", "webm", "m4v", "aiff", "caf"]
            .compactMap { UTType(filenameExtension: $0) }
        return [.audio, .movie, .mpeg4Movie, .mp3, .wav] + extendedTypes
    }

    private var uploadArea: some View {
        Button {
            showImporter = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.blue)
                    .frame(width: 38)
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedFile?.lastPathComponent ?? "Перетащи файл сюда или выбери его")
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("MP3 · WAV · M4A · MP4 · MOV · FLAC · OGG · OPUS · MKV")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Label("Выбрать файл", systemImage: "folder")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.blue)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 70)
            .background(isDropTargeted ? Color.blue.opacity(0.13) : Color.blue.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .stroke(
                        Color.blue.opacity(isDropTargeted ? 0.8 : 0.30),
                        style: StrokeStyle(lineWidth: isDropTargeted ? 2 : 1, dash: [6, 4])
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
        .disabled(running || downloadingModel)
        .accessibilityHint("Нажми для выбора файла или перетащи его в эту область")
    }

    private var selectors: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 16) {
                modelSelector.frame(maxWidth: .infinity, alignment: .leading)
                languageSelector.frame(width: 205, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 12) {
                modelSelector
                languageSelector.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var modelSelector: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Модель распознавания")
                .font(.subheadline.weight(.medium))

            HStack(spacing: 10) {
                Picker("Модель", selection: $model) {
                    Text("Qwen3-ASR 0.6B · рекомендована").tag("qwen06")
                    Text("Qwen3-ASR 1.7B · точнее, тяжелее").tag("qwen17")
                    Text("Whisper Medium").tag("whisper-medium")
                    Text("Whisper Large-v3 Turbo · быстрее").tag("whisper-turbo")
                    Text("Whisper Large-v3 · максимальная точность").tag("whisper-large")
                    Text("Whisper Base · компактная").tag("whisper-base")
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
                .disabled(running || downloadingModel)
                .layoutPriority(1)

                if modelAvailability[model] == true {
                    Label("Загружена", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.green)
                        .frame(minWidth: 146)
                } else if checkingModels {
                    Label("Проверка…", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 146)
                } else if downloadingModel {
                    Label("Загрузка…", systemImage: "arrow.down.circle")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.blue)
                        .frame(minWidth: 146)
                } else {
                    Button {
                        startModelDownload()
                    } label: {
                        Label("Загрузить модель", systemImage: "arrow.down.circle.fill")
                            .frame(minWidth: 146)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .fixedSize()
                    .disabled(running || modelAvailability[model] == nil)
                }
            }

            Text(modelDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var languageSelector: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Язык").font(.subheadline.weight(.medium))
            Picker("Язык", selection: $language) {
                Text("Автоопределение").tag("auto")
                Text("Русский").tag("Russian")
                Text("Английский").tag("English")
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .disabled(running || downloadingModel)
            Text("Автоматически определяет язык записи.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                startTranscription()
            } label: {
                Label(running ? "Распознавание…" : "Распознать", systemImage: running ? "waveform" : "play.fill")
                    .frame(minWidth: 132)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(running || downloadingModel || selectedFile == nil || modelAvailability[model] != true)

            if running {
                Button("Остановить", role: .destructive) {
                    stopProcess()
                }
                .controlSize(.large)
            }

            Spacer(minLength: 8)

            if let output = outputURL {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([output])
                } label: {
                    Label("Открыть TXT", systemImage: "doc.text")
                }
                .controlSize(.large)
            }

            Button {
                guard !transcript.isEmpty else { return }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(transcript, forType: .string)
            } label: {
                Label("Копировать", systemImage: "doc.on.doc")
            }
            .controlSize(.large)
            .disabled(transcript.isEmpty)
        }
    }

    @ViewBuilder
    private var progressPanel: some View {
        Group {
            if downloadingModel {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(status)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 8)
                        Text("\(Int((downloadProgress * 100).rounded()))%")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.blue)
                        Button("Отменить") { stopProcess() }
                            .buttonStyle(.borderless)
                            .font(.caption)
                    }
                    progressTrack(downloadProgress)
                    if !downloadDetail.isEmpty {
                        Text(downloadDetail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Color.secondary.opacity(0.055))
                .clipShape(RoundedRectangle(cornerRadius: 11))
            } else if running || progress > 0 {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(status)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 8)
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.blue)
                    }
                    progressTrack(progress)
                    if !progressDetail.isEmpty {
                        Text(progressDetail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Color.secondary.opacity(0.055))
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
        }
    }

    private func progressTrack(_ value: Double) -> some View {
        GeometryReader { barGeometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.16))
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: barGeometry.size.width * min(1, max(0, value)))
            }
        }
        .frame(height: 10)
    }

    private var footer: some View {
        HStack {
            Text("kranval audio · файлы обрабатываются на этом Mac")
            Spacer()
            Text("macOS · Apple Silicon")
        }
        .font(.caption2)
        .foregroundStyle(.tertiary)
        .padding(.horizontal, 20)
        .padding(.vertical, 9)
    }

    private func setSelectedFile(_ url: URL) {
        selectedFile = url
        transcript = ""
        outputURL = nil
        progress = 0
        progressDetail = ""
        status = "Файл готов к распознаванию"
    }

    private func startTranscription() {
        guard modelAvailability[model] == true else {
            errorText = "Сначала загрузи выбранную модель кнопкой «Загрузить»."
            return
        }
        guard let file = selectedFile else { return }
        guard pythonExecutable != nil else {
            errorText = "В комплекте приложения не найден встроенный Python. Переустанови kranval audio."
            return
        }

        let backend = runtimeDirectory.appendingPathComponent("backend.py")
        guard FileManager.default.fileExists(atPath: backend.path) else {
            errorText = "Не найден обработчик распознавания. Переустанови kranval audio."
            return
        }

        let scoped = file.startAccessingSecurityScopedResource()
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("kranvalAudio", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let normalizedAudio = temporaryDirectory.appendingPathComponent("audio.wav")
        let outputFile = file.deletingPathExtension().appendingPathExtension("txt")
        do {
            try FileManager.default.createDirectory(
                at: temporaryDirectory,
                withIntermediateDirectories: true
            )
        } catch {
            if scoped { file.stopAccessingSecurityScopedResource() }
            errorText = error.localizedDescription
            return
        }

        let session = AudioPreparationSession()
        audioPreparation = session
        preparingAudio = true
        running = true
        cancelledByUser = false
        progress = 0
        progressDetail = "Подготовка аудио…"
        status = "Подготавливаю аудио для распознавания…"

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                do {
                    try AudioConverter.convertToWav(
                        input: file,
                        output: normalizedAudio,
                        onReaderCreated: { session.attach($0) },
                        onProgress: { value in
                            DispatchQueue.main.async {
                                guard self.audioPreparation === session else { return }
                                self.progress = min(0.12, max(0, value * 0.12))
                                self.progressDetail = "Подготовка аудио…"
                            }
                        }
                    )
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    if session.isCancelled { throw CancellationError() }
                    DispatchQueue.main.async {
                        guard self.audioPreparation === session else { return }
                        self.status = "Использую дополнительный декодер…"
                        self.progressDetail = "Подготовка аудио…"
                    }
                    try AudioConverter.convertWithFFmpeg(
                        input: file,
                        output: normalizedAudio,
                        executable: self.ffmpegExecutable,
                        session: session
                    )
                }
                if session.isCancelled { throw CancellationError() }

                DispatchQueue.main.async {
                    guard self.audioPreparation === session else {
                        if scoped { file.stopAccessingSecurityScopedResource() }
                        try? FileManager.default.removeItem(at: temporaryDirectory)
                        return
                    }
                    if session.isCancelled {
                        self.audioPreparation = nil
                        self.preparingAudio = false
                        self.running = false
                        if scoped { file.stopAccessingSecurityScopedResource() }
                        try? FileManager.default.removeItem(at: temporaryDirectory)
                        self.status = "Подготовка аудио отменена"
                        return
                    }
                    self.audioPreparation = nil
                    self.preparingAudio = false
                    self.status = "Аудио подготовлено. Запускаю распознавание…"
                    self.launchTranscriptionProcess(
                        backend: backend,
                        normalizedAudio: normalizedAudio,
                        outputFile: outputFile,
                        temporaryDirectory: temporaryDirectory,
                        sourceFile: file,
                        securityScoped: scoped
                    )
                }
            } catch {
                DispatchQueue.main.async {
                    if self.audioPreparation === session {
                        self.audioPreparation = nil
                        self.preparingAudio = false
                        self.running = false
                        if scoped { file.stopAccessingSecurityScopedResource() }
                        try? FileManager.default.removeItem(at: temporaryDirectory)
                        if error is CancellationError {
                            self.status = "Подготовка аудио отменена"
                        } else {
                            self.status = "Не удалось подготовить аудио"
                            self.errorText = error.localizedDescription
                        }
                    }
                }
            }
        }
    }

    private func launchTranscriptionProcess(
        backend: URL,
        normalizedAudio: URL,
        outputFile: URL,
        temporaryDirectory: URL,
        sourceFile: URL,
        securityScoped: Bool
    ) {
        guard let python = pythonExecutable else {
            if securityScoped { sourceFile.stopAccessingSecurityScopedResource() }
            try? FileManager.default.removeItem(at: temporaryDirectory)
            running = false
            errorText = "Не найден встроенный Python. Переустанови kranval audio."
            return
        }

        let task = Process()
        task.executableURL = python
        task.arguments = [backend.path, normalizedAudio.path, model, language, outputFile.path]
        task.environment = pythonEnvironment()

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        let outputQueue = DispatchQueue(label: "com.kranval.transcriber.output")
        var buffer = ""
        var lastPublishedPercent = -1
        var lastPublishedStatus = ""

        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }

            outputQueue.async {
                buffer += String(decoding: data, as: UTF8.self)
                    .replacingOccurrences(of: "\r", with: "\n")

                let lines = buffer.components(separatedBy: .newlines)
                buffer = lines.last ?? ""

                for line in lines.dropLast() {
                    if line.hasPrefix("STATUS:") {
                        let value = String(line.dropFirst(7))
                        if value != lastPublishedStatus {
                            lastPublishedStatus = value
                            DispatchQueue.main.async { status = value }
                        }
                        continue
                    }

                    if line.hasPrefix("PROGRESS:") {
                        if let value = Double(line.dropFirst(9)) {
                            let normalized = min(1, max(0, value))
                            DispatchQueue.main.async { progress = normalized }
                        }
                        continue
                    }

                    if line.hasPrefix("OUTPUT:") {
                        let path = String(line.dropFirst(7))
                        DispatchQueue.main.async { outputURL = URL(fileURLWithPath: path) }
                        continue
                    }

                    if line.hasPrefix("RESULT:") {
                        let value = String(line.dropFirst(7))
                        DispatchQueue.main.async { transcript = value }
                        continue
                    }

                    // Whisper tqdm: 20%|...| 8388/42506 [00:59<04:19, ...]
                    if let percentRange = line.range(
                        of: #"^\s*\d{1,3}%"#,
                        options: .regularExpression
                    ) {
                        let token = String(line[percentRange]).trimmingCharacters(in: .whitespaces)
                        let numberText = String(token.dropLast())
                        if let percent = Int(numberText), percent != lastPublishedPercent {
                            lastPublishedPercent = percent
                            let normalized = Double(min(100, max(0, percent))) / 100.0

                            var detail = ""
                            if let bracketStart = line.firstIndex(of: "["),
                               let bracketEnd = line[bracketStart...].firstIndex(of: "]") {
                                detail = String(line[line.index(after: bracketStart)..<bracketEnd])
                                if let etaRange = detail.range(
                                    of: #"<([^,]+)"#,
                                    options: .regularExpression
                                ) {
                                    let eta = String(detail[etaRange].dropFirst())
                                    detail = "Осталось примерно \(eta)"
                                } else {
                                    detail = ""
                                }
                            }

                            DispatchQueue.main.async {
                                progress = 0.12 + normalized * 0.88
                                progressDetail = detail
                            }
                        }
                    }
                }
            }
        }

        task.terminationHandler = { finishedTask in
            pipe.fileHandleForReading.readabilityHandler = nil
            outputQueue.sync {}
            if securityScoped { sourceFile.stopAccessingSecurityScopedResource() }
            try? FileManager.default.removeItem(at: temporaryDirectory)

            DispatchQueue.main.async {
                running = false
                preparingAudio = false
                process = nil
                if finishedTask.terminationStatus == 0 {
                    progress = 1
                    progressDetail = "Завершено"
                    status = "Готово. Текст сохранён рядом с исходным файлом."
                } else {
                    status = "Распознавание завершилось с ошибкой. См. сообщение выше."
                }
            }
        }

        do {
            try task.run()
            process = task
        } catch {
            if securityScoped { sourceFile.stopAccessingSecurityScopedResource() }
            try? FileManager.default.removeItem(at: temporaryDirectory)
            running = false
            process = nil
            errorText = error.localizedDescription
        }
    }

    private func refreshModelStatuses() {
        guard !checkingModels && !running && !downloadingModel else { return }
        checkingModels = true

        statusProcess = launchManagerProcess(
            arguments: ["status-all"],
            onLine: { line in
                guard line.hasPrefix("MODEL_STATUS:") else { return }
                let fields = line.split(separator: ":", omittingEmptySubsequences: false)
                guard fields.count >= 4 else { return }
                let code = String(fields[1])
                modelAvailability[code] = fields[2] == "1"
            },
            onExit: { _ in
                checkingModels = false
                statusProcess = nil
            }
        )

        if statusProcess == nil { checkingModels = false }
    }

    private func startModelDownload() {
        guard modelAvailability[model] != true, !downloadingModel, !running else { return }

        let selectedModel = model
        cancelledByUser = false
        downloadingModel = true
        downloadProgress = 0
        downloadDetail = "Подготовка загрузки…"
        progress = 0
        progressDetail = ""
        status = "Подготавливаю загрузку модели…"

        process = launchManagerProcess(
            arguments: ["download", selectedModel],
            onLine: { line in
                if line.hasPrefix("STATUS:") {
                    status = String(line.dropFirst(7))
                } else if line.hasPrefix("DOWNLOAD_PROGRESS:") {
                    let fields = line.split(
                        separator: ":",
                        maxSplits: 2,
                        omittingEmptySubsequences: false
                    )
                    if fields.count >= 3, let value = Double(fields[1]) {
                        downloadProgress = min(1, max(0, value))
                        downloadDetail = String(fields[2])
                    }
                } else if line.hasPrefix("ERROR:") {
                    status = "Ошибка загрузки модели"
                    errorText = String(line.dropFirst(6))
                }
            },
            onExit: { exitCode in
                downloadingModel = false
                process = nil

                if exitCode == 0 {
                    modelAvailability[selectedModel] = true
                    downloadProgress = 1
                    downloadDetail = "Модель проверена и готова к работе"
                    status = "Модель успешно загружена"
                } else if cancelledByUser {
                    cancelledByUser = false
                    status = "Загрузка отменена. Её можно продолжить позже."
                    downloadDetail = "Часть уже загруженных данных сохранена"
                    refreshModelStatuses()
                } else {
                    status = "Не удалось загрузить модель"
                    if errorText == nil {
                        errorText = "Проверь подключение к интернету и попробуй ещё раз. Незавершённая загрузка будет продолжена, если источник это поддерживает."
                    }
                    refreshModelStatuses()
                }
            }
        )

        if process == nil { downloadingModel = false }
    }

    private func launchManagerProcess(
        arguments: [String],
        onLine: @escaping (String) -> Void,
        onExit: @escaping (Int32) -> Void
    ) -> Process? {
        let script = runtimeDirectory.appendingPathComponent("model_manager.py")
        guard FileManager.default.fileExists(atPath: script.path) else {
            errorText = "Не найден менеджер моделей kranval audio."
            return nil
        }

        guard let python = pythonExecutable else {
            errorText = "Не найден встроенный Python. Переустанови kranval audio."
            return nil
        }
        let task = Process()
        task.executableURL = python
        task.arguments = [script.path] + arguments
        task.environment = pythonEnvironment()

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        let outputQueue = DispatchQueue(label: "com.kranval.transcriber.model-manager")
        var buffer = ""

        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }

            outputQueue.async {
                buffer += String(decoding: data, as: UTF8.self)
                    .replacingOccurrences(of: "\r", with: "\n")
                let lines = buffer.components(separatedBy: .newlines)
                buffer = lines.last ?? ""

                for line in lines.dropLast() where !line.isEmpty {
                    let message = line
                    DispatchQueue.main.async { onLine(message) }
                }
            }
        }

        task.terminationHandler = { finishedTask in
            pipe.fileHandleForReading.readabilityHandler = nil
            outputQueue.sync {}
            DispatchQueue.main.async {
                onExit(finishedTask.terminationStatus)
            }
        }

        do {
            try task.run()
            return task
        } catch {
            errorText = error.localizedDescription
            return nil
        }
    }

    private func stopProcess() {
        if preparingAudio {
            status = "Отменяю подготовку аудио…"
            audioPreparation?.cancel()
            return
        }
        if downloadingModel {
            cancelledByUser = true
            status = "Отменяю загрузку…"
        } else {
            status = "Останавливаю…"
        }
        process?.terminate()
    }
}
