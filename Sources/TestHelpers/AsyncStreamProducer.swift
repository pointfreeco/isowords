import Foundation

public final class AsyncStreamProducer<Element: Sendable>: @unchecked Sendable {
  private let lock = NSLock()
  private var continuations: [AsyncStream<Element>.Continuation] = []

  public init() {}

  public var continuation: Continuation {
    Continuation(continuations: lock.withLock { continuations })
  }

  public var stream: AsyncStream<Element> {
    AsyncStream { continuation in
      lock.withLock { continuations.append(continuation) }
    }
  }

  public struct Continuation: Sendable {
    fileprivate var continuations: [AsyncStream<Element>.Continuation]

    public func yield(_ value: Element) {
      for continuation in self.continuations {
        continuation.yield(value)
      }
    }

    public func yield(with result: Result<Element, Never>) {
      for continuation in self.continuations {
        continuation.yield(with: result)
      }
    }

    public func finish() {
      for continuation in self.continuations {
        continuation.finish()
      }
    }
  }
}
