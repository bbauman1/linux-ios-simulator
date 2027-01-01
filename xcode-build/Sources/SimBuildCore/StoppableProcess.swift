import Foundation

/// The program to take along, for the signal handler, which can't get at anything else.
nonisolated(unsafe) private var running: pid_t = 0

extension Process {
    /// Runs to the end, and takes along whatever it started if this program is told to stop. Otherwise a build that is stopped
    /// leaves a compiler setup behind that writes into `.sim` for many minutes. Returns the status.
    public func runStoppably() throws -> Int32 {
        let signals = [SIGINT, SIGTERM, SIGHUP]
        // Whoever starts this from a thread of Dispatch, as Swift's tools do, passes on that these are blocked, also to what is started below.
        var mask = sigset_t()
        sigemptyset(&mask)
        for number in signals { sigaddset(&mask, number) }
        pthread_sigmask(SIG_UNBLOCK, &mask, nil)
        try run()
        running = processIdentifier
        for number in signals {
            // Only calls that are allowed in a signal handler.
            signal(number) { number in
                let child = running
                if child > 0 {
                    // Foundation starts each program in a group of its own.
                    kill(getpgid(child) == child ? -child : child, SIGTERM)
                }
                signal(number, SIG_DFL)
                raise(number)
            }
        }
        waitUntilExit()
        running = 0
        for number in signals { signal(number, SIG_DFL) }
        return terminationStatus
    }
}
