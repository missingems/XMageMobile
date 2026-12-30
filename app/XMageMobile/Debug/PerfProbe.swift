#if DEBUG
import QuartzCore
import UIKit

final class PerfProbe: NSObject {
    static let shared = PerfProbe()

    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var windowStart: CFTimeInterval = 0
    private var frames = 0
    private var late = 0
    private var longest: CFTimeInterval = 0
    private var cpuStart = 0.0
    private var drawnStart = 0

    func startIfRequested() {
        guard link == nil, UserDefaults.standard.bool(forKey: "perfProbe") else { return }
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        guard last > 0 else {
            last = now
            windowStart = now
            cpuStart = Self.cpuSeconds
            return
        }
        let gap = now - last
        last = now
        frames += 1
        longest = max(longest, gap)
        if gap > link.duration * 1.5 { late += 1 }
        let span = now - windowStart
        guard span >= 5 else { return }
        let cpu = Self.cpuSeconds
        print("perf table \(Int((Double(TableRenderer.framesDrawn - drawnStart) / span).rounded())) fps \(Int((Double(frames) / span).rounded())) late \(late) longest \(Int(longest * 1000))ms cpu \(Int((cpu - cpuStart) / span * 100))% memory \(Self.footprint)MB thermal \(ProcessInfo.processInfo.thermalState.rawValue)")
        windowStart = now
        cpuStart = cpu
        drawnStart = TableRenderer.framesDrawn
        frames = 0
        late = 0
        longest = 0
    }

    private static var cpuSeconds: Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
    }

    private static var footprint: Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Int(info.phys_footprint / 1_048_576) : 0
    }
}
#endif
