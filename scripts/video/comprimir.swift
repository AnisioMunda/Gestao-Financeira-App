// Recomprime um MP4 para H.264 com bitrate fixo (padrão 5 Mbps) e AAC.
import AVFoundation
let src = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let out = URL(fileURLWithPath: CommandLine.arguments[2])
let kbps = CommandLine.arguments.count > 3 ? Int(CommandLine.arguments[3])! : 5000
try? FileManager.default.removeItem(at: out)
let reader = try! AVAssetReader(asset: src)
let writer = try! AVAssetWriter(outputURL: out, fileType: .mp4)
let vt = src.tracks(withMediaType: .video)[0], at = src.tracks(withMediaType: .audio)[0]
let vOut = AVAssetReaderTrackOutput(track: vt, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
let aOut = AVAssetReaderTrackOutput(track: at, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
reader.add(vOut); reader.add(aOut)
let vIn = AVAssetWriterInput(mediaType: .video, outputSettings: [
  AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 1920, AVVideoHeightKey: 1080,
  AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: kbps * 1000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 60]])
let aIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192000])
vIn.expectsMediaDataInRealTime = false; aIn.expectsMediaDataInRealTime = false
writer.add(vIn); writer.add(aIn)
reader.startReading(); writer.startWriting(); writer.startSession(atSourceTime: .zero)
let g = DispatchGroup()
func pump(_ input: AVAssetWriterInput, _ output: AVAssetReaderOutput, _ q: String) {
  g.enter()
  input.requestMediaDataWhenReady(on: DispatchQueue(label: q)) {
    while input.isReadyForMoreMediaData {
      if let b = output.copyNextSampleBuffer() { input.append(b) } else { input.markAsFinished(); g.leave(); return }
    }
  }
}
pump(vIn, vOut, "v"); pump(aIn, aOut, "a")
g.wait()
let s = DispatchSemaphore(value: 0)
writer.finishWriting { s.signal() }; s.wait()
print("Estado:", writer.status.rawValue, writer.error?.localizedDescription ?? "ok")
