// Sintetiza uma trilha original (instrumental, leve e otimista) para o vídeo do Kumbu.
// Uso: musica <duracao_em_segundos> <saida.wav>
import Foundation

let D = Double(CommandLine.arguments[1])!
let outPath = CommandLine.arguments[2]
let sr = 44100.0
let N = Int(D * sr)
var L = [Float](repeating: 0, count: N), R = [Float](repeating: 0, count: N)

let bpm = 104.0, beat = 60.0 / bpm, bar = beat * 4
let nBars = Int(ceil(D / bar))
let outroStart = D - 6.5                       // cartão de fecho
func midiHz(_ m: Double) -> Double { 440 * pow(2, (m - 69) / 12) }
let twoPi = 2 * Double.pi

// Progressão I–V–vi–IV (Dó maior)
let chords: [[Double]] = [[60, 64, 67], [59, 62, 67], [57, 60, 64], [57, 60, 65]]
let roots: [Double] = [36, 43, 45, 41]

var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(Int64(bitPattern: seed >> 11) % 2_000_000) / 1_000_000 - 1 }

func add(_ start: Double, _ len: Double, gainL: Double, gainR: Double, _ f: (Double) -> Double) {
  let s0 = max(0, Int(start * sr)), s1 = min(N, Int((start + len) * sr))
  if s0 >= s1 { return }
  for i in s0..<s1 {
    let t = Double(i) / sr - start
    let v = f(t)
    L[i] += Float(v * gainL); R[i] += Float(v * gainR)
  }
}

// Intensidade por secção
func drumsOn(_ time: Double) -> Bool { time >= bar * 2 && time < outroStart - 0.2 }
func clapOn(_ time: Double) -> Bool { time >= bar * 4 && time < outroStart - 0.2 }

for b in 0..<nBars {
  let t0 = Double(b) * bar
  let isLast = t0 >= outroStart - bar
  let ci = isLast ? 0 : b % 4
  let ch = chords[ci]

  // PAD: harmónicos suaves, dois osciladores ligeiramente desafinados (estéreo)
  let padLen = isLast ? D - t0 : bar + 0.5
  for n in ch {
    let f = midiHz(n)
    let s0 = Int(t0 * sr), s1 = min(N, Int((t0 + padLen) * sr))
    if s0 >= s1 { continue }
    for i in s0..<s1 {
      let t = Double(i) / sr - t0
      let att = min(1, t / 0.35)
      let rel = isLast ? 1 : min(1, max(0, (padLen - t) / 0.5))
      let env = att * rel * 0.045
      var vl = 0.0, vr = 0.0
      for k in 1...6 {
        let kk = Double(k), amp = 1 / (kk * kk * 0.6 + 0.4)
        vl += sin(twoPi * f * 1.0025 * kk * t) * amp
        vr += sin(twoPi * f * 0.9975 * kk * t + 0.7) * amp
      }
      L[i] += Float(vl * env); R[i] += Float(vr * env)
    }
  }

  // ARPEJO tipo marimba em colcheias, com eco ping-pong
  let arp = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[0] + 24, ch[2] + 12, ch[1] + 12, ch[2] + 12, ch[0] + 24]
  for (j, n) in arp.enumerated() {
    let st = t0 + Double(j) * beat / 2
    if st >= D - 0.3 { break }
    if isLast && j > 0 { break }
    let f = midiHz(n)
    let vel = (j % 2 == 0 ? 1.0 : 0.72) * (b < 2 ? 0.75 : 1.0)
    let pluck: (Double) -> Double = { t in
      vel * (sin(twoPi * f * t) * exp(-t * 7) + 0.35 * sin(twoPi * f * 4 * t) * exp(-t * 22) + 0.15 * sin(twoPi * f * 2 * t) * exp(-t * 12)) * min(1, t / 0.003)
    }
    let pan = j % 2 == 0 ? 0.42 : 0.58
    add(st, 1.2, gainL: 0.11 * (1 - pan) * 2, gainR: 0.11 * pan * 2, pluck)
    // ecos (3/4 de tempo), alternando lados
    for e in 1...3 {
      let g = 0.11 * pow(0.38, Double(e))
      add(st + Double(e) * beat * 0.75, 1.2, gainL: e % 2 == 1 ? g * 1.4 : g * 0.4, gainR: e % 2 == 1 ? g * 0.4 : g * 1.4, pluck)
    }
  }

  // BAIXO
  if t0 >= bar * 2 && !isLast {
    let f = midiHz(roots[ci])
    for (pos, len) in [(0.0, 1.4), (2.0, 1.2), (3.5, 0.45)] {
      add(t0 + pos * beat, len * beat, gainL: 0.16, gainR: 0.16) { t in
        let env = min(1, t / 0.006) * exp(-t * 2.2) * min(1, max(0, (len * beat - t) / 0.03))
        return (sin(twoPi * f * t) + 0.25 * sin(twoPi * f * 2 * t)) * env
      }
    }
  }

  // BATERIA
  for q in 0..<8 {
    let st = t0 + Double(q) * beat / 2
    if !drumsOn(st) { continue }
    if q == 0 || q == 4 || q == 5 && b % 2 == 1 {        // bombo
      var ph = 0.0
      var last = -1.0
      add(st, 0.4, gainL: 0.42, gainR: 0.42) { t in
        let fr = 48 + 110 * exp(-t * 32)
        if last >= 0 { ph += twoPi * fr * (t - last) }
        last = t
        return sin(ph) * exp(-t * 8)
      }
    }
    if (q == 2 || q == 6) && clapOn(st) {                // palmas
      var prev = 0.0
      add(st, 0.25, gainL: 0.16, gainR: 0.16) { t in
        let n = noise(); let hp = n - prev; prev = n
        let burst = t < 0.03 ? (1 + 0.6 * sin(t * 900)) : 1
        return (hp * 0.6 * exp(-t * 16) * burst + sin(twoPi * 210 * t) * exp(-t * 30) * 0.4)
      }
    }
    if q % 2 == 1 {                                      // chimbal
      var p1 = 0.0, p2 = 0.0
      add(st, 0.06, gainL: 0.05, gainR: 0.07) { t in
        let n = noise(); let h1 = n - p1; p1 = n; let h2 = h1 - p2; p2 = h1
        return h2 * exp(-t * 70)
      }
    }
  }
}

// Masterização: fade-in, fade-out, saturação suave e normalização
let fadeIn = 0.8, fadeOut = 4.5
var peak: Float = 0
for i in 0..<N {
  let t = Double(i) / sr
  var g = min(1, t / fadeIn)
  if t > D - fadeOut { g *= max(0, (D - t) / fadeOut) }
  L[i] = Float(tanh(Double(L[i]) * 1.1)) * Float(g)
  R[i] = Float(tanh(Double(R[i]) * 1.1)) * Float(g)
  peak = max(peak, abs(L[i]), abs(R[i]))
}
let norm: Float = 0.85 / max(peak, 0.0001)

// WAV 16-bit estéreo
var data = Data()
func le<T: FixedWidthInteger>(_ v: T) { var x = v.littleEndian; withUnsafeBytes(of: &x) { data.append(contentsOf: $0) } }
let bytes = UInt32(N * 4)
data.append("RIFF".data(using: .ascii)!); le(UInt32(36) + bytes); data.append("WAVEfmt ".data(using: .ascii)!)
le(UInt32(16)); le(UInt16(1)); le(UInt16(2)); le(UInt32(44100)); le(UInt32(44100 * 4)); le(UInt16(4)); le(UInt16(16))
data.append("data".data(using: .ascii)!); le(bytes)
data.reserveCapacity(data.count + N * 4)
for i in 0..<N {
  le(Int16(max(-1, min(1, L[i] * norm)) * 32767)); le(Int16(max(-1, min(1, R[i] * norm)) * 32767))
}
try! data.write(to: URL(fileURLWithPath: outPath))
print("Trilha:", String(format: "%.1f s", D), "pico antes de normalizar:", peak)
