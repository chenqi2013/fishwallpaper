import SpriteKit

/// Small bounded analytic waves supply refraction without a full-screen fluid simulation.
final class WatchWaterShader {
    let shader: SKShader
    private let viewport = SKUniform(name: "u_view", vectorFloat2: SIMD2<Float>(208, 252))
    private let bedSize = SKUniform(name: "u_bed", vectorFloat2: SIMD2<Float>(448, 252))
    private let clock = SKUniform(name: "u_clock", float: 0)
    private let motion = SKUniform(name: "u_motion", float: 1)
    private let light = SKUniform(name: "u_light", float: 0.5)
    private let waves = (0..<8).map { SKUniform(name: "u_wave\($0)", vectorFloat4: SIMD4<Float>(0, 0, -1, 0)) }
    init() {
        shader = SKShader(source: """
        vec2 waveOffset(vec2 p, vec4 w, vec2 viewport) {
            if (w.z < 0.0 || w.w < 0.001) return vec2(0.0);
            vec2 d = p - w.xy * viewport;
            float r = length(d), edge = r - (3.0 + w.z * 35.0);
            float a = sin(edge * 1.15) * exp(-abs(edge) * 0.23) * exp(-w.z * 0.9) * w.w;
            return d / max(1.0, r) * a * 1.3;
        }
        void main() {
            vec2 p = (v_tex_coord - vec2(0.5)) * u_bed + u_view * 0.5;
            vec2 d = waveOffset(p,u_wave0,u_view) + waveOffset(p,u_wave1,u_view) + waveOffset(p,u_wave2,u_view) + waveOffset(p,u_wave3,u_view)
                   + waveOffset(p,u_wave4,u_view) + waveOffset(p,u_wave5,u_view) + waveOffset(p,u_wave6,u_view) + waveOffset(p,u_wave7,u_view);
            float t = u_clock * u_motion;
            d += vec2(sin(p.y*0.031+t*0.31),cos(p.x*0.028-t*0.25))*0.22;
            vec2 uv = clamp(v_tex_coord + d * u_motion / u_bed, vec2(0.001), vec2(0.999));
            vec4 color = texture2D(u_texture,uv);
            vec2 q = p / 34.0;
            float field = sin(q.x*1.9+sin(q.y*1.5+t*0.16)) + sin(q.y*2.1+sin(q.x*1.4-t*0.13));
            float caustic = pow(max(0.0,1.0-abs(field)*0.8),12.0);
            color.rgb += vec3(0.88,0.96,0.91) * caustic * u_light * 0.048;
            color.rgb += vec3(length(d)*0.006*u_motion);
            gl_FragColor = color;
        }
        """)
        shader.uniforms = [viewport, bedSize, clock, motion, light] + waves
    }
    func update(size: CGSize, bed: CGSize, time: Double, caustic: Double, night: Bool, reduced: Bool, pulses: [WatchWaterPulse]) {
        viewport.vectorFloat2Value = SIMD2(Float(max(1, size.width)), Float(max(1, size.height)))
        bedSize.vectorFloat2Value = SIMD2(Float(max(1, bed.width)), Float(max(1, bed.height)))
        clock.floatValue = Float(time); motion.floatValue = reduced ? 0 : 1
        light.floatValue = Float(caustic * (night ? 0.25 : 1))
        for i in 0..<8 {
            if i < pulses.count {
                let p = pulses[i], phaseAge = p.age * p.speed / 35
                waves[i].vectorFloat4Value = SIMD4(Float(p.point.x), Float(1 - p.point.y), Float(phaseAge), Float(p.opacity * exp(phaseAge * 0.9)))
            } else { waves[i].vectorFloat4Value = SIMD4(0, 0, -1, 0) }
        }
    }
}
