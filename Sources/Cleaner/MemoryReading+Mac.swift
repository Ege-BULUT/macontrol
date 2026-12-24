import Darwin
import Foundation

extension MemoryReading {
    /// The figures Activity Monitor shows; nil when the kernel does not answer.
    public static func current() -> MemoryReading? {
        var pages = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let answer = withUnsafeMutablePointer(to: &pages) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(host, HOST_VM_INFO64, $0, &count) }
        }
        guard answer == KERN_SUCCESS else { return nil }
        var swap = xsw_usage(), size = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &size, nil, 0) != 0 { swap = xsw_usage() }
        var level: Int32 = 1
        size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) != 0 { level = 1 }
        let page = UInt64(getpagesize())
        return MemoryReading(
            total: ProcessInfo.processInfo.physicalMemory,
            programs: (UInt64(pages.internal_page_count) - min(UInt64(pages.purgeable_count), UInt64(pages.internal_page_count))) * page,
            system: UInt64(pages.wire_count) * page, compressed: UInt64(pages.compressor_page_count) * page, swap: swap.xsu_used,
            pressure: level >= 4 ? .critical : level >= 2 ? .tight : .normal
        )
    }
}

extension ProgramMemory {
    /// This user's programs, by Activity Monitor's "Memory": what a program would hold with nothing squeezed or moved out,
    /// so the sum can be more than this Mac has. `apart`: apps to list under their own name, though they lie in another one.
    public static func current(apart: Set<String> = []) -> [ProgramMemory] {
        grouped(ProcessSnapshot.userProcessIDs().compactMap { id in
            var usage = rusage_info_v4()
            let answer = withUnsafeMutablePointer(to: &usage) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(id, RUSAGE_INFO_V4, $0) }
            }
            guard answer == 0, let path = ProcessSnapshot.executablePath(of: id) ?? name(of: id) else { return nil }
            return (id, path, usage.ri_phys_footprint)
        }, apart: apart)
    }

    /// For a program whose file is gone since it started, as after an update: the kernel has no path for it any more.
    private static func name(of process: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: 256)
        guard proc_name(process, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return buffer.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
    }
}
