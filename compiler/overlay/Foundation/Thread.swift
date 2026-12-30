extension Thread {
  /// GNUstep keeps a priority for the running thread only. Setting another thread's does nothing.
  public var threadPriority: Double {
    get { Thread.threadPriority() }
    set { if self === Thread.current { Thread.setThreadPriority(newValue) } }
  }
}
