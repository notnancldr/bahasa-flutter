import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, AVAudioPlayerDelegate {
  private let worker = DispatchQueue(label: "basa.voice")
  private var player: AVAudioPlayer?

  private var playbackId: Int?
  private var voiceChannel: FlutterMethodChannel?

  private func finishPlayback(_ event: String) {
    player?.delegate = nil
    player?.stop()
    player = nil
    if let id = playbackId { voiceChannel?.invokeMethod(event, arguments: id) }
    playbackId = nil
  }

  func audioPlayerDidFinishPlaying(_ source: AVAudioPlayer, successfully flag: Bool) {
    if source === player { finishPlayback(flag ? "completed" : "failed") }
  }

  func audioPlayerDecodeErrorDidOccur(_ source: AVAudioPlayer, error: Error?) {
    if source === player { finishPlayback("failed") }
  }

  func audioPlayerBeginInterruption(_ source: AVAudioPlayer) {
    if source === player { finishPlayback("stopped") }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BasaVoice") else {return}
    let channel = FlutterMethodChannel(name: "basa/voice", binaryMessenger: registrar.messenger())
    voiceChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {result(FlutterMethodNotImplemented); return}
      let failure = FlutterError(code: "audio", message: nil, details: nil)
      if call.method == "stop" {
        self.finishPlayback("stopped")
        result(nil)
        return
      }
      guard let args = call.arguments as? [String: Any], let path = args["path"] as? String else {
        result(failure)
        return
      }
      let url = URL(fileURLWithPath: path)
      if call.method == "play" {
        do {
          self.finishPlayback("stopped")
          self.playbackId = args["session"] as? Int
          try AVAudioSession.sharedInstance().setCategory(.playback)
          self.player = try AVAudioPlayer(contentsOf: url)
          self.player?.delegate = self
          if self.player?.play() == true {
            self.voiceChannel?.invokeMethod("started", arguments: self.playbackId)
            result(nil)
          } else {
            self.finishPlayback("failed")
            result(failure)
          }
        } catch {
          self.finishPlayback("failed")
          result(failure)
        }
        return
      }
      self.worker.async {
        do {
          if call.method == "space" {
            let size = try FileManager.default.attributesOfFileSystem(forPath: path)[.systemFreeSize]
            DispatchQueue.main.async {result(size)}
            return
          }
          if call.method == "encode" {
            try autoreleasepool {try Self.encode(args, url)}
          }
          let valid = try Self.validate(url)
          DispatchQueue.main.async {result(valid)}
        } catch {DispatchQueue.main.async {result(failure)}}
      }
    }
  }

  private static func encode(_ args: [String:Any], _ url: URL) throws {
    guard let rate = args["rate"] as? Int, (8000...48000).contains(rate),
          let samples = args["pcm"] as? FlutterStandardTypedData,
          samples.data.count > 0, samples.data.count <= rate * 29 * 4 else {
      throw CocoaError(.fileReadCorruptFile)
    }
    let file = try AVAudioFile(forWriting: url, settings: [
      AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate,
      AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 48000
    ])
    let count = AVAudioFrameCount(samples.data.count / 4)
    guard let pcm = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count),
          let dst = pcm.floatChannelData?[0] else {throw CocoaError(.fileReadCorruptFile)}
    pcm.frameLength = count
    samples.data.copyBytes(to: UnsafeMutableRawBufferPointer(start: dst, count: Int(count) * 4))
    try file.write(from: pcm)
  }

  private static func validate(_ url: URL) throws -> Bool {
    let file = try AVAudioFile(forReading: url)
    let format = file.fileFormat
    guard format.streamDescription.pointee.mFormatID == kAudioFormatMPEG4AAC,
          format.channelCount == 1, (8000...48000).contains(format.sampleRate),
          file.length > 0, Double(file.length) <= 30 * format.sampleRate,
          let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096)
    else {return false}
    var frames = 0
    repeat {
      try file.read(into: buffer, frameCount: 4096)
      frames += Int(buffer.frameLength)
      if frames > Int(format.sampleRate * 30) {return false}
    } while buffer.frameLength > 0
    return frames > 0
  }
}
