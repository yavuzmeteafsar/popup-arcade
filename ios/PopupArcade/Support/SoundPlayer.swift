import AVFoundation
import ArcadeKit

final class SoundPlayer: @unchecked Sendable {
    static let settingKey = "sound"
    static let shared = SoundPlayer()

    private let queue = DispatchQueue(label: "com.yavuzmeteafsar.popuparcade.sound", qos: .userInteractive)
    private let engine = AVAudioEngine()
    private var nodes: [AVAudioPlayerNode] = []
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var nextNode = 0
    private var loaded = false
    private var suspended = false

    private init() {}

    private var enabled: Bool {
        UserDefaults.standard.object(forKey: Self.settingKey) as? Bool ?? true
    }

    func resume() {
        queue.async { [self] in
            suspended = false
            guard enabled else { return }
            load()
            start()
        }
    }

    func pause() {
        queue.async { [self] in
            suspended = true
            if engine.isRunning { engine.pause() }
        }
    }

    func settingChanged() {
        if enabled {
            resume()
            play(.chip)
        } else {
            queue.async { [self] in
                if !enabled && engine.isRunning { engine.pause() }
            }
        }
    }

    func play(_ sound: Sound, after delay: Double = 0) {
        play([SoundCue(sound, delay: delay)])
    }

    func play(_ cues: [SoundCue]) {
        guard !cues.isEmpty, enabled else { return }
        for cue in cues {
            if cue.delay > 0 {
                queue.asyncAfter(deadline: .now() + cue.delay) { [self] in fire(cue.sound) }
            } else {
                queue.async { [self] in fire(cue.sound) }
            }
        }
    }

    private func fire(_ sound: Sound) {
        guard enabled, !suspended else { return }
        load()
        guard let buffer = buffers[sound], !nodes.isEmpty, start() else { return }
        let node = nodes[nextNode]
        nextNode = (nextNode + 1) % nodes.count
        node.volume = sound.gain
        node.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        node.play()
    }

    @discardableResult
    private func start() -> Bool {
        if engine.isRunning { return true }
        guard !nodes.isEmpty else { return false }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
            try engine.start()
            return engine.isRunning
        } catch {
            return false
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        for sound in Sound.allCases {
            guard
                let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
                let file = try? AVAudioFile(forReading: url),
                let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                (try? file.read(into: buffer)) != nil
            else { continue }
            buffers[sound] = buffer
        }
        guard let format = buffers.values.first?.format else { return }
        for _ in 0..<10 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes.append(node)
        }
        engine.prepare()
    }
}
