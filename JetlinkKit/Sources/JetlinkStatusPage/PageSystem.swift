import Foundation

/// The computer behind the page: the installer's answers and the runs that
/// change them, updates, restarts and keeping the box awake. JetlinkLinux's
/// `PageHost` on an installed Jetson or PC; none elsewhere.
public protocol PageSystem: AnyObject, Sendable {
  /// What the System and Settings screens show (`GET /api/system`).
  func info() -> [String: Any]
  /// Runs the installer with these answers, in its own words
  /// (`power: always`); the server restarts.
  func apply(_ settings: [String: String]) throws(PageSystemError)
  /// `repo` and `ref`, BluePilot's fork: for `update`, the GitHub repository
  /// (owner/name) and the release or branch to move to; for `refs`, the
  /// repository whose releases and branches to list. Nil keeps what is set.
  func perform(_ action: PageAction, seconds: Int?, repo: String?, ref: String?) throws(PageSystemError) -> [String: Any]
  /// The settings or update run, if any (`GET /api/task`).
  func task() -> [String: Any]
}

extension PageSystem {
  public func perform(_ action: PageAction, seconds: Int?) throws(PageSystemError) -> [String: Any] {
    try perform(action, seconds: seconds, repo: nil, ref: nil)
  }
}

/// What the page's System screen can ask of the computer.
public enum PageAction: String, Sendable, CaseIterable {
  case restart, reboot, poweroff, update
  case checkUpdate = "check_update"
  case keepAwake = "keep_awake"
  /// BluePilot's fork: the repositories an update may follow, and the
  /// releases and branches with a ready-made server in one of them
  case repos, refs

  /// Takes the server or the computer down: never while the car drives.
  public var interruptsComma: Bool {
    switch self {
    case .restart, .reboot, .poweroff, .update: true
    case .checkUpdate, .keepAwake, .repos, .refs: false
    }
  }
}

/// BluePilot's fork: what the page may pass to `jetlink update`, as the
/// jetlink command and the installer check it again.
public enum PageRef {
  /// A GitHub owner/name.
  public static func validRepo(_ text: String) -> Bool {
    text.wholeMatch(of: /[A-Za-z0-9-]+\/[A-Za-z0-9._-]+/) != nil
  }

  /// A tag or branch name: it goes into git and a URL and nothing else.
  public static func validRef(_ text: String) -> Bool {
    text.wholeMatch(of: /[A-Za-z0-9][A-Za-z0-9._\/-]{0,99}/) != nil && !text.contains("..") && !text.hasSuffix(".lock")
      && !text.hasSuffix("/")
  }
}

public enum PageSystemError: Error, Equatable, CustomStringConvertible {
  /// The request was understood and cannot be done now, or here.
  case refused(String)
  /// It was tried and failed.
  case failed(String)

  public var description: String {
    switch self {
    case .refused(let text), .failed(let text): text
    }
  }

  var status: Int {
    if case .refused = self { 409 } else { 500 }
  }
}
