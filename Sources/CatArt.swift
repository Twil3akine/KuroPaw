import CoreGraphics
import Foundation
import simd

/// Local coordinates are forward, height and lateral distance from the spine.
private typealias V = SIMD3<Double>

private func mix(_ a: V, _ b: V, _ t: Double) -> V { a + (b - a) * t }

struct CatArt {
    let c: CGContext
    let coat: Appearance
    let pose: Pose

    private var t: Double { pose.time }
    private var breath: Double { pose.quiet ? 0 : sin(2.7 * t) }
    private var rest: Double { max(pose.sleep, pose.relax) }
    private var bound: Double { pose.walk * (1 - cos(2 * pose.stride)) / 2 }
    private var bob: Double { 5.7 * bound + 3.2 * pose.surprise + 2 * pose.tap }
    private var low: Double { max(rest, pose.hold * 0.63) }
    private var spin: Double { pose.tuck > 0 ? pose.roll : 0 }
    private var pivot: Double { 33 * pose.tuck }
    private var floor: Double { 105 - 2 * bound + 6 * rest - 9 * pose.tuck - 6 * sin(pose.dizzy * .pi) }
    private var yaw: Double { pose.yaw }
    private var headYaw: Double { yaw - (0.20 + 0.29 * rest) * sin(yaw) * (1 - pose.walk) }
    private var center: V {
        let y = 51 + bob + 1.1 * breath - 11 * low - 18 * pose.sleep - 4 * pose.walk
        let standing = V(18 + 4 * low + 4 * pose.walk, y, 0)
        let sitting = mix(standing, V(11, 54.5 + breath, 0), pose.sit)
        let rolling = mix(sitting, V(9, 37, 0), pose.tuck)
        return mix(rolling, V(19, 23, 0), pose.dizzy)
    }

    private func project(_ point: V) -> CGPoint {
        let f = point.x * cos(spin) + (point.y - pivot) * sin(spin)
        let height = (point.y - pivot) * cos(spin) - point.x * sin(spin) + pivot + 7 * pose.tuck
        let flip = (yaw > 0 ? -1.0 : 1.0) * .pi * pose.dizzy
        let y = (height - 25) * cos(flip) + point.z * sin(flip) + 25
        let side = point.z * cos(flip) - (height - 25) * sin(flip)
        let x = f * sin(yaw) + side * cos(yaw)
        let z = f * cos(yaw) - side * sin(yaw)
        let scale = 1 - 0.16 * sin(pose.dizzy * .pi) - 0.22 * abs(cos(yaw)) * pose.dizzy
        return CGPoint(x: 64 + x * scale, y: 64 + (floor - 64 - y * 0.943 + z * 0.332) * scale)
    }

    private func onHead(_ f: Double, _ h: Double, _ s: Double) -> CGPoint {
        let tilt = 0.09 * sin(t * 1.6) * (pose.quiet ? 0 : 1) + pose.paw * pose.tap * 0.19
            - 0.20 * pose.sleep * sin(yaw) + 0.07 * pose.walk * sin(pose.stride)
        let pitch = 0.15 - 0.19 * rest - 0.035 * pose.sleep - 0.18 * pose.hold
            + pose.tap * 0.1 - 1.22 * pose.dizzy
        let angle = (headYaw - yaw) * (1 - pose.dizzy) + sin(yaw) * 0.61 * pose.dizzy
        let side = s * cos(tilt) - h * sin(tilt)
        let up = s * sin(tilt) + h * cos(tilt)
        let forward = f * cos(pitch) - up * sin(pitch)
        let height = up * cos(pitch) + f * sin(pitch)
        let v = V(forward * cos(angle) - side * sin(angle), height,
                  side * cos(angle) + forward * sin(angle))
        return project(center + v * (1 - 0.09 * pose.tuck - 0.06 * pose.dizzy))
    }

    func draw(in box: CGRect) {
        let resolution = abs(c.convertToDeviceSpace(box).width)
        var fur = Silhouette(resolution: resolution)
        c.saved {
            c.translateBy(x: box.minX, y: box.minY)
            c.scaleBy(x: box.width / 128, y: box.height / 128)
            c.setLineCap(.round)
            c.setLineJoin(.round)
            shadow()
            tail(&fur)
            trunk(&fur)
            legs(&fur)
            head(&fur)
            fur.paint(c, outline: coat.outline, shading: coat.shading)
            forelegShade()
            face()
            accents()
        }
    }

    private func trunk(_ fur: inout Silhouette) {
        let h = 29 + bob - 13 * low + 0.75 * breath
        let hips = V(-16 - 4 * pose.walk + 4 * pose.sit, h - 10.3 * pose.sit + 6 * pose.dizzy, 0)
        let shoulders = V(13 - 5 * pose.sit, h - 6 * pose.hold + 5 * pose.sit, 0)
        let hip = mix(hips, V(-8, 30, 0), pose.tuck)
        let chest = mix(shoulders, V(6, 28, 0), pose.tuck)
        fur.segment(project(hip), project(chest), 18 + pose.sit, 18.8 - 1.8 * pose.sit, blend: 7)
        fur.segment(project(chest), project(center), 16, 16, blend: 6)
    }

    private func head(_ fur: inout Silhouette) {
        let r = 22.2 - 1.8 * pose.tuck
        fur.segment(onHead(0, 0, -2.5), onHead(0, 0, 2.5), r, r, blend: 3)
        for s in [-1.0, 1.0] {
            let flick = pose.quiet ? 0 : pow(max(0, cos(t * 1.4 + s)), 48)
            let start = onHead(-0.7, 10, s * 12)
            let tip = onHead(-2, 39 - 4 * flick - 2 * s - 5 * pose.tuck, s * (16.2 + 3 * flick))
            fur.segment(start, tip, 11.5, 1.88, blend: 5.1)
        }
    }

    private func legs(_ fur: inout Silhouette) {
        for front in [true, false] {
            for side in [-1.0, 1.0] {
                let phase = pose.stride + (front ? 0 : .pi) + (side > 0 ? .pi : 0)
                let step = 10.4 * sin(phase) * pose.walk
                let up = 10 * max(0, cos(phase)) * pose.walk
                let rootX = (front ? 14.0 : -17.0) + (front ? 1 : -1) * pose.walk * 3
                let rootY = 25 + bob - low * 10 - (front ? pose.hold * 6 : 0)
                let standing = V(rootX, rootY, side * 9.5)
                let root = mix(standing, V(front ? 13 : -11, front ? 31 : 19, side * 8.5), pose.sit)
                let height = 7 + up + pose.surprise * 6 + bound * 1.5
                var foot = V(rootX + step + (front ? 2.5 : -2.5), height, side * 10.5)
                foot = mix(foot, V(front ? 22 : 1, 6.5, side * 9), rest)
                foot = mix(foot, V(front ? 15 : 5, 6.8, side * 8.5), pose.sit)
                if front { foot = mix(foot, V(47, 5.7, side * 6.5), pose.hold) }
                foot = mix(foot, V(front ? 5 : -6, 17, side * 8), pose.tuck)
                let kick = 2.6 * sin(t * 18 + phase)
                foot = mix(foot, V(front ? 13 : -19, -2 + kick, side * 6), pose.dizzy)
                // Move the same anatomical paw along the same arc at every viewing angle.
                let striking = front && (pose.paw == side || pose.paw == 0)
                let hit = striking ? pose.tap * (1 - pose.hold) : 0
                if hit > 0 {
                    foot = mix(foot, V(45.5, 10, side * 9.5), hit)
                    foot.y += 34 * hit * (1 - hit)
                }
                let start = project(root)
                let tip = project(foot)
                if hit > 0.72 && !pose.quiet {
                    let visible = smooth(fur.distance(at: tip) / 6)
                    if visible > 0 { impact(at: tip, intensity: smooth((hit - 0.72) / 0.28) * visible) }
                }
                let fold = front ? 0 : pose.sit + rest
                let bend = (front ? -2 : 3.2) * pose.walk + 3.2 * fold
                let knee = CGPoint(x: start.x + 0.52 * (tip.x - start.x) + bend * sin(yaw),
                                   y: start.y + 0.52 * (tip.y - start.y) + bend * cos(yaw) * 0.332)
                fur.segment(start, knee, 9.3, 7.9 + 3.1 * fold, blend: 5.6)
                fur.segment(knee, tip, 7.6 + 3.1 * fold, 7.4, blend: 2.2)
            }
        }
    }

    // Draw before the silhouette so a strike behind the body stays behind it.
    private func impact(at tip: CGPoint, intensity: Double) {
        c.saved {
            c.translateBy(x: tip.x, y: tip.y)
            c.rotate(by: atan2(0.332 * cos(yaw), sin(yaw)))
            for i in [-1.0, 0, 1] {
                c.saved {
                    c.rotate(by: i * 0.47)
                    let dash = shape { p in p.move(10, 0); p.line(10 + 3.4 * intensity, 0) }
                    c.stroke(dash, 0xFFFEF8, 3.8, intensity)
                    c.stroke(dash, 0x111018, 1.9, intensity)
                }
            }
        }
    }

    private func tail(_ fur: inout Silhouette) {
        let wave = pose.quiet ? 0 : sin(2.65 * t)
        let h = 29 - 12 * low + bob
        let a = mix(V(-26, h, 0), V(-22, 9 - 7.7 * cos(yaw), 0), pose.sit)
        let sweep = -29 * exp(-6 * pow(sin(yaw), 2)) * tanh(9 * sin(yaw))
        let b = V(-45 - 7 * pose.walk, h + 8, sweep + wave * 4)
        let d = V(-40 - 11 * pose.walk + 5 * wave, 85 + 2 * wave - pose.walk * 23, sweep + wave * 8)
        let control = V(-47 - pose.walk * 9, 73 - pose.walk * 22, sweep + 5)
        let side = yaw > 0 ? -1.0 : 1.0
        var previous = project(a)
        for i in 1...12 {
            let u = Double(i) / 12, v = 1 - u
            let aWeight = v * v * v, bWeight = 3 * u * v * v
            let cWeight = 3 * u * u * v, dWeight = u * u * u
            var tip = a * aWeight + b * bWeight
            tip += control * cWeight + d * dWeight
            let curl = V(-32 * cos(u * 2.85), 16 - 10 * u + wave * 1.5 * u, side * 21 * sin(u * 2.32))
            let spread = (cos(yaw) >= 0 ? side : -side) * (16 + 24 * abs(cos(yaw)))
            var ground = V(-22 - 25 * u, 9 - 10 * sin(1.63 * u) + 2.5 * u * wave, spread * u)
            ground.y += (ground.x * cos(yaw) - ground.z * sin(yaw)) * 0.35
            tip = tip * max(0, 1 - pose.sit - rest) + ground * pose.sit + curl * rest
            tip = mix(tip, V(-23 - 34 * u, 39 + 14 * sin(2 * u) + wave * u * 5, 4), pose.dizzy)
            tip = mix(tip, V(-17 * cos(u * 3), 26 - 9 * sin(u * 3), side * 14), pose.tuck)
            let next = project(tip)
            let width = 5.9 - 3.7 * u
            fur.segment(previous, next, width + 0.31, width, blend: 0.08)
            previous = next
        }
    }

    private func forelegShade() {
        guard coat.shading && pose.sit > 0 && cos(yaw) > -0.36 else { return }
        let side = sin(yaw) > 0 ? -1.0 : 1.0
        let arm = shape { p in
            p.move(to: project(V(6, 24, 12 * side)))
            p.addCurve(to: project(V(8, 3, 10 * side)),
                       control1: project(V(8, 16, 12 * side)),
                       control2: project(V(5, 8, 11 * side)))
            p.addQuadCurve(to: project(V(6, 24, 12 * side)),
                           control: project(V(8, 13, 12 * side)))
        }
        c.paint(arm, 0x46444A, 0.94 * pose.sit)
    }

    private func face() {
        let head = project(center)
        if coat.shading && cos(headYaw) > 0.04 && pose.tuck < 0.15 && pose.dizzy < 0.12 {
            c.saved {
                c.translateBy(x: head.x, y: head.y)
                if yaw > 0 { c.scaleBy(x: -1, y: 1) }
                let chin = shape { p in
                    p.move(21.5, -7)
                    p.curve(28, 7, 15, 23, -2, 21.3)
                    p.curve(14, 21, 26, 8, 21.5, -7)
                }
                c.paint(chin, 0x48484E, 0.82)
            }
        }
        let blink = smooth(1 - abs(t.truncatingRemainder(dividingBy: 4.9) - 2.27) / 0.115)
        let close = max(blink, pose.sleep, pose.surprise)
        for s in [-1.0, 1.0] {
            let theta = s * 0.48
            let x = 18.6 * cos(theta), z = 18.6 * sin(theta)
            let p = onHead(x, -2.8, z)
            let right = onHead(x - sin(theta), -2.8, z + cos(theta))
            let lower = onHead(x, -3.8, z)
            let basis = CGAffineTransform(a: right.x - p.x, b: right.y - p.y,
                                          c: lower.x - p.x, d: lower.y - p.y, tx: p.x, ty: p.y)
            guard basis.a * basis.d - basis.b * basis.c > 0.13 else { continue }
            c.saved {
                c.concatenate(basis)
                c.scaleBy(x: 1.08, y: 1 - 0.12 * rest)
                let radius = 4.85 + 0.5 * pose.tap
                if pose.dazed > 0.35 {
                    let spiral = shape { p in
                        p.move(0, 0)
                        for i in 1...36 {
                            let theta = Double(i) * 0.35 - t * 7
                            let r = radius * Double(i) / 36
                            p.line(r * cos(theta), r * sin(theta))
                        }
                    }
                    c.stroke(spiral, coat.eyes.color, 1.5)
                } else if close > 0.65 {
                    let eye = shape { p in
                        p.move(-radius, 0)
                        p.quad(0, pose.surprise > 0.35 ? -4.1 : 4.2, radius, 0)
                    }
                    c.stroke(eye, coat.eyes.color, 1.7)
                } else {
                    let height = radius * (1 - close * 0.95 - 0.2 * rest)
                    c.stroke(oval(0, 0, radius, height), coat.eyes.color, 1.84)
                }
            }
        }
    }

    private func shadow() {
        guard coat.shading else { return }
        c.saved {
            c.translateBy(x: 65, y: 108 + rest * 6)
            c.scaleBy(x: 44 - 10 * pose.tuck, y: 10)
            let ramp = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: [rgb(0x070712, 0.23 - 0.11 * bound), rgb(0x070712, 0)] as CFArray,
                                  locations: nil)!
            c.drawRadialGradient(ramp, startCenter: .zero, startRadius: 0,
                                 endCenter: .zero, endRadius: 1, options: [])
        }
    }

    private func accents() {
        if pose.dizzy > 0.35 {
            let p = project(center)
            for i in 0..<5 {
                let phase = Double(i) * 2 * .pi / 5 + t * 5
                c.sparkle(x: p.x + 19 * cos(phase), y: p.y - 30 + 7 * sin(phase),
                          radius: pose.dizzy * (4 + sin(phase)), color: 0xFBC451)
            }
        }
        if pose.surprise > 0.25 {
            for side in [-1.0, 1.0] {
                for line in [0.0, 5.5] {
                    let x = 64 + (43 + line) * side
                    let arc = shape { p in p.move(x, 63); p.quad(x + 4 * side, 74, x, 85) }
                    c.stroke(arc, 0xFFFEF8, 3.5, pose.surprise)
                    c.stroke(arc, 0x16151C, 1.55, pose.surprise)
                }
            }
        }
        guard pose.sleep > 0.55 && !pose.quiet else { return }
        for offset in [0.0, 0.5] {
            let phase = (t * 0.42 + offset).truncatingRemainder(dividingBy: 1)
            let opacity = smooth(phase * 6) * smooth(5 * (1 - phase)) * pose.sleep
            c.saved {
                let x = yaw > 0 ? 55 - 16 * phase : 73 + 16 * phase
                c.translateBy(x: x, y: 62 - 32 * phase)
                c.rotate(by: 0.16 * sin(t * 2 + offset * 6))
                let r = 3.7 + phase * 2.4
                let z = shape { p in
                    p.move(-r, -r); p.line(r, -r); p.line(-r, r); p.line(r, r)
                }
                c.stroke(z, 0xFFFEF8, 5, opacity)
                c.stroke(z, 0x16151C, 2.6, opacity)
            }
        }
    }
}
