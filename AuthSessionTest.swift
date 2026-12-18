
import UIKit
import AuthenticationServices

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions:
        [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = TestViewController()
        self.window = window
        window.makeKeyAndVisible()
        return true
    }
}

final class TestViewController: UIViewController,
    ASWebAuthenticationPresentationContextProviding {

    private var session: ASWebAuthenticationSession?
    private var startTime: TimeInterval = 0
    private var logView = UITextView()
    private var startButton = UIButton(type: .system)
    private var copyButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let titleLabel = UILabel()
        titleLabel.text = "AuthSessionTest"
        titleLabel.font = .boldSystemFont(ofSize: 26)
        titleLabel.textAlignment = .center

        let subtitle = UILabel()
        subtitle.text = "Independent Apple authentication test"
        subtitle.font = .systemFont(ofSize: 14)
        subtitle.textAlignment = .center
        subtitle.numberOfLines = 0

        startButton.setTitle("Start Test", for: .normal)
        startButton.titleLabel?.font = .boldSystemFont(ofSize: 20)
        startButton.addTarget(
            self,
            action: #selector(startTest),
            for: .touchUpInside
        )

        copyButton.setTitle("Copy Report", for: .normal)
        copyButton.addTarget(
            self,
            action: #selector(copyReport),
            for: .touchUpInside
        )

        logView.isEditable = false
        logView.font = .monospacedSystemFont(
            ofSize: 12,
            weight: .regular
        )
        logView.backgroundColor = .secondarySystemBackground
        logView.layer.cornerRadius = 10

        let stack = UIStackView(arrangedSubviews: [
            titleLabel,
            subtitle,
            startButton,
            copyButton,
            logView
        ])

        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 20
            ),
            stack.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -20
            ),
            stack.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),
            stack.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            )
        ])

        log("=== AuthSessionTest V1.0 ===")
        log("iOS: \(UIDevice.current.systemVersion)")
        log("Device: \(UIDevice.current.model)")
        log("Bundle: \(Bundle.main.bundleIdentifier ?? "Unknown")")
        log("Test website: https://example.com")
        log("Ready")
    }

    private func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"

        let line = "[\(formatter.string(from: Date()))] \(message)\n"
        logView.text += line

        let length = (logView.text as NSString).length
        if length > 0 {
            logView.scrollRangeToVisible(
                NSRange(location: length - 1, length: 1)
            )
        }
    }

    @objc private func startTest() {
        guard session == nil else {
            log("A test is already running")
            return
        }

        guard let url = URL(string: "https://example.com"),
              let window = view.window else {
            log("Test unavailable: no URL or window")
            return
        }

        log("--- New test ---")
        log("Application state: \(UIApplication.shared.applicationState.rawValue)")
        log("Window available: YES")
        log("Window is key: \(window.isKeyWindow)")
        log("Main thread: \(Thread.isMainThread)")

        let testSession = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: "authsessiontest"
        ) { [weak self] _, error in

            let onMain = Thread.isMainThread
            let completionTime = ProcessInfo.processInfo.systemUptime

            DispatchQueue.main.async {
                guard let self = self else { return }

                let elapsed = (
                    completionTime - self.startTime
                ) * 1000

                self.log("Completion received")
                self.log(String(
                    format: "Elapsed: %.1f ms",
                    elapsed
                ))
                self.log("Completion on main thread: \(onMain)")

                if let error = error as NSError? {
                    self.log("Error domain: \(error.domain)")
                    self.log("Error code: \(error.code)")

                    if let underlying =
                        error.userInfo[NSUnderlyingErrorKey]
                        as? NSError {
                        self.log("Underlying domain: \(underlying.domain)")
                        self.log("Underlying code: \(underlying.code)")
                    } else {
                        self.log("Underlying error: ABSENT")
                    }
                } else {
                    self.log("Completion error: NONE")
                }

                self.session = nil
                self.startButton.isEnabled = true
                self.log("--- Test finished ---")
            }
        }

        testSession.presentationContextProvider = self
        testSession.prefersEphemeralWebBrowserSession = false

        session = testSession
        startButton.isEnabled = false

        log("Presentation provider: SET")
        log("Ephemeral session: NO")

        startTime = ProcessInfo.processInfo.systemUptime
        log("Calling start()")

        let started = testSession.start()
        log("start() returned: \(started ? "YES" : "NO")")

        if !started {
            session = nil
            startButton.isEnabled = true
        }
    }

    func presentationAnchor(
        for session: ASWebAuthenticationSession
    ) -> ASPresentationAnchor {
        log("Presentation anchor requested")
        return view.window ?? ASPresentationAnchor()
    }

    @objc private func copyReport() {
        UIPasteboard.general.string = logView.text
        copyButton.setTitle("Copied!", for: .normal)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.copyButton.setTitle(
                "Copy Report",
                for: .normal
            )
        }
    }
}
