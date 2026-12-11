// Monta o vídeo demonstrativo do Kumbu: gravação da app + textos + trilha musical.
// Uso: montar <demo.mp4> <roteiro.json> <logo.png> <saida.mp4> [musica.wav | --dry]
import AVFoundation
import AppKit
import QuartzCore

let args = CommandLine.arguments
let demoURL = URL(fileURLWithPath: args[1])
let roteiro = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: args[2]))) as! [[String: Any]]
let logo = NSImage(contentsOfFile: args[3])!
let outURL = URL(fileURLWithPath: args[4])
let workDir = outURL.deletingLastPathComponent()

let W: CGFloat = 1920, H: CGFloat = 1080
func R(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: H - top - h, width: w, height: h) }
func hex(_ v: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
}
let DARK: UInt32 = 0x0B2E29, DARK2: UInt32 = 0x0F3D36, GOLD: UInt32 = 0xF5B701, TEXT: UInt32 = 0xEEF6F3, SOFT: UInt32 = 0xBFD8D2
func t(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 600) }

// Telemóvel: altura 960, à direita.
let srcSize = CGSize(width: 1320, height: 2868)
let phoneH: CGFloat = 960, sc = phoneH / srcSize.height, phoneW = srcSize.width * sc
let phoneX: CGFloat = W - 170 - phoneW, phoneTop: CGFloat = 60

// 2) Composição (sem narração: cada cena dura o tempo de ler o texto)
let demo = AVURLAsset(url: demoURL)
let srcV = demo.tracks(withMediaType: .video)[0]
let comp = AVMutableComposition()
let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!

struct Seg { var start: Double; var end: Double; var data: [String: Any] }
var segs: [Seg] = []
var cursor = 0.0
let frame = 1.0 / 30
for (i, seg) in roteiro.enumerated() {
  let a = seg["a"] as! Double, b = seg["b"] as! Double
  let isCard = (seg["kind"] as! String) == "card"
  let clip = b - a
  let chars = Double(((seg["title"] as? String) ?? "").count + ((seg["sub"] as? String) ?? "").count)
  let read = 2.2 + chars / 19.0          // tempo confortável de leitura
  let L: Double = isCard ? (i == 0 ? 5.0 : 6.5) : max(clip, read)
  var used = 0.0
  if clip > 0.05 {
    try! vTrack.insertTimeRange(CMTimeRange(start: t(a), duration: t(clip)), of: srcV, at: t(cursor))
    used = clip
  }
  if L - used > 0.01 {
    let fs = max(a, b - frame)
    try! vTrack.insertTimeRange(CMTimeRange(start: t(fs), duration: t(frame)), of: srcV, at: t(cursor + used))
    vTrack.scaleTimeRange(CMTimeRange(start: t(cursor + used), duration: t(frame)), toDuration: t(L - used))
  }
  segs.append(Seg(start: cursor, end: cursor + L, data: seg))
  cursor += L
}
let D = cursor
print(String(format: "Duração total: %.3f s", D))
if args.count > 5 && args[5] == "--dry" { exit(0) }
// trilha musical
if args.count > 5 {
  let music = AVURLAsset(url: URL(fileURLWithPath: args[5]))
  let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
  let md = min(CMTimeGetSeconds(music.duration), D)
  try! aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: t(md)), of: music.tracks(withMediaType: .audio)[0], at: .zero)
}

let vc = AVMutableVideoComposition()
vc.renderSize = CGSize(width: W, height: H)
vc.frameDuration = CMTime(value: 1, timescale: 30)
let ins = AVMutableVideoCompositionInstruction()
ins.timeRange = CMTimeRange(start: .zero, duration: comp.duration)
ins.backgroundColor = hex(DARK)
let li = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
li.setTransform(CGAffineTransform(scaleX: sc, y: sc).concatenating(CGAffineTransform(translationX: phoneX, y: phoneTop)), at: .zero)
ins.layerInstructions = [li]
vc.instructions = [ins]

// 3) Camadas
func imageFrom(_ draw: (CGContext) -> Void) -> CGImage {
  let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  draw(ctx); return ctx.makeImage()!
}
let hole = R(phoneX, phoneTop, phoneW, phoneH)
let holePath = CGPath(roundedRect: hole, cornerWidth: 54, cornerHeight: 54, transform: nil)
let overlay = imageFrom { c in
  // fundo em degradê com recorte arredondado para o telemóvel
  let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [hex(0x0E3D36), hex(0x082420)] as CFArray, locations: [0, 1])!
  c.saveGState()
  c.addRect(CGRect(x: 0, y: 0, width: W, height: H)); c.addPath(holePath)
  c.clip(using: .evenOdd)
  c.drawLinearGradient(grad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])
  // brilho suave dourado atrás do telemóvel
  let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [hex(0x00B08A, 0.28), hex(0x00B08A, 0)] as CFArray, locations: [0, 1])!
  c.drawRadialGradient(glow, startCenter: CGPoint(x: hole.midX, y: hole.midY), startRadius: 0, endCenter: CGPoint(x: hole.midX, y: hole.midY), endRadius: 720, options: [])
  // moldura
  c.addPath(CGPath(roundedRect: hole.insetBy(dx: -9, dy: -9), cornerWidth: 63, cornerHeight: 63, transform: nil))
  c.setLineWidth(18); c.setStrokeColor(hex(0x1F4F47)); c.strokePath()
  c.restoreGState()
}

let parent = CALayer(); parent.frame = CGRect(x: 0, y: 0, width: W, height: H)
let videoLayer = CALayer(); videoLayer.frame = parent.frame
parent.addSublayer(videoLayer)
let ov = CALayer(); ov.frame = parent.frame; ov.contents = overlay
parent.addSublayer(ov)

// Texto desenhado num bitmap (CATextLayer não aparece na exportação).
func text(_ s: String, font: String, size: CGFloat, color: UInt32, frame: CGRect, lineSpacing: CGFloat = 0, center: Bool = false) -> CALayer {
  let ps = NSMutableParagraphStyle(); ps.lineSpacing = lineSpacing; ps.alignment = center ? .center : .left
  let str = NSAttributedString(string: s, attributes: [
    .font: NSFont(name: font, size: size)!, .foregroundColor: NSColor(cgColor: hex(color))!, .paragraphStyle: ps])
  let k: CGFloat = 2
  let ctx = CGContext(data: nil, width: Int(frame.width * k), height: Int(frame.height * k), bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.scaleBy(x: k, y: k)
  let prev = NSGraphicsContext.current
  NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
  str.draw(with: NSRect(x: 0, y: 0, width: frame.width, height: frame.height),
           options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
  NSGraphicsContext.current = prev
  let l = CALayer()
  l.contents = ctx.makeImage()
  l.frame = frame
  return l
}
func fadeWindow(_ layer: CALayer, _ s: Double, _ e: Double, fadeIn: Double = 0.45, fadeOut: Double = 0.35, rise: CGFloat = 0) {
  layer.opacity = 0
  let k = CAKeyframeAnimation(keyPath: "opacity")
  let s0 = max(s, 0.0001), e1 = min(e, D - 0.0001)
  k.values = [0, 0, 1, 1, 0, 0]
  k.keyTimes = [0, s0 / D, (s0 + fadeIn) / D, (e1 - fadeOut) / D, e1 / D, 1].map { NSNumber(value: $0) }
  k.beginTime = AVCoreAnimationBeginTimeAtZero; k.duration = D
  k.isRemovedOnCompletion = false; k.fillMode = .both
  layer.add(k, forKey: "op")
  if rise != 0 {
    let p = CAKeyframeAnimation(keyPath: "position.y")
    let y = layer.position.y
    p.values = [y - rise, y - rise, y, y]
    p.keyTimes = [0, s0 / D, (s0 + fadeIn + 0.15) / D, 1].map { NSNumber(value: $0) }
    p.timingFunctions = [CAMediaTimingFunction(name: .linear), CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .linear)]
    p.beginTime = AVCoreAnimationBeginTimeAtZero; p.duration = D
    p.isRemovedOnCompletion = false; p.fillMode = .both
    layer.add(p, forKey: "rise")
  }
}

// logotipo fixo no canto
let smallLogo = CALayer()
smallLogo.frame = R(150, 80, 293, 80); smallLogo.contents = logo; smallLogo.contentsGravity = .resizeAspect
parent.addSublayer(smallLogo)

// barra de progresso
let track = CALayer(); track.frame = R(150, 960, 1000, 6); track.backgroundColor = hex(0x1F4F47); track.cornerRadius = 3
parent.addSublayer(track)
let bar = CALayer(); bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.frame = R(150, 960, 1000, 6)
bar.backgroundColor = hex(GOLD); bar.cornerRadius = 3
let pb = CABasicAnimation(keyPath: "transform.scale.x"); pb.fromValue = 0.0; pb.toValue = 1.0
pb.beginTime = AVCoreAnimationBeginTimeAtZero; pb.duration = D; pb.isRemovedOnCompletion = false; pb.fillMode = .both
bar.add(pb, forKey: "p"); parent.addSublayer(bar)

for s in segs where (s.data["kind"] as! String) == "app" {
  let g = CALayer(); g.frame = parent.frame
  let accent = CALayer(); accent.frame = R(150, 352, 90, 8); accent.backgroundColor = hex(GOLD); accent.cornerRadius = 4
  g.addSublayer(accent)
  g.addSublayer(text((s.data["eyebrow"] as! String).uppercased(), font: "AvenirNext-DemiBold", size: 30, color: GOLD, frame: R(150, 380, 1000, 50)))
  g.addSublayer(text(s.data["title"] as! String, font: "AvenirNext-Bold", size: 78, color: TEXT, frame: R(150, 440, 1040, 220), lineSpacing: -6))
  let titleLines: CGFloat = (s.data["title"] as! String).count > 24 ? 2 : 1
  let subTop: CGFloat = 440 + titleLines * 100 + 30
  g.addSublayer(text(s.data["sub"] as! String, font: "AvenirNext-Medium", size: 38, color: SOFT, frame: R(150, subTop, 1000, 220), lineSpacing: 8))
  parent.addSublayer(g)
  fadeWindow(g, s.start + 0.15, s.end, rise: 24)
}

// cartões de abertura e fecho
for (idx, s) in segs.enumerated() where (s.data["kind"] as! String) == "card" {
  let c = CALayer(); c.frame = parent.frame
  let bg = CAGradientLayer(); bg.frame = parent.frame
  bg.colors = [hex(0x0E3D36), hex(0x072019)]; bg.startPoint = CGPoint(x: 0, y: 1); bg.endPoint = CGPoint(x: 1, y: 0)
  c.addSublayer(bg)
  let lg = CALayer(); lg.frame = R((W - 1100) / 2, 250, 1100, 300); lg.contents = logo; lg.contentsGravity = .resizeAspect
  c.addSublayer(lg)
  let line = CALayer(); line.frame = R((W - 140) / 2, 610, 140, 10); line.backgroundColor = hex(GOLD); line.cornerRadius = 5
  c.addSublayer(line)
  c.addSublayer(text(s.data["title"] as! String, font: "AvenirNext-DemiBold", size: 56, color: TEXT, frame: R(160, 660, W - 320, 90), center: true))
  c.addSublayer(text(s.data["sub"] as! String, font: "AvenirNext-Medium", size: 36, color: SOFT, frame: R(160, 760, W - 320, 60), center: true))
  parent.addSublayer(c)
  let first = idx == 0, last = idx == segs.count - 1
  fadeWindow(c, first ? 0 : s.start, last ? D : s.end + 0.3, fadeIn: first ? 0.0001 : 0.6, fadeOut: last ? 0.0001 : 0.6)
}

vc.animationTool = AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: parent)

// 4) Exportar
try? FileManager.default.removeItem(at: outURL)
let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPreset1920x1080)!
ex.outputURL = outURL; ex.outputFileType = .mp4; ex.videoComposition = vc
let sem = DispatchSemaphore(value: 0)
ex.exportAsynchronously { sem.signal() }
sem.wait()
print("Estado:", ex.status.rawValue, ex.error?.localizedDescription ?? "ok")
