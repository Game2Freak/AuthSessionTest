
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
    private var logView = UITextView()
    private var copyButton = UIButton(type: .system)
    private var testButtons: [UIButton] = []
    private var attempt = 0
    private var activeAttempt: Int?

    private let testNames = [
        "Legacy API - Standard",
        "Modern API - Standard",
        "Legacy API - Ephemeral",
        "Modern API - Ephemeral"
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground

        let titleLabel = UILabel()
        titleLabel.text = "AuthSessionTest V2.0"
        titleLabel.font = .boldSystemFont(ofSize: 24)
        titleLabel.textAlignment = .center

        let subtitle = UILabel()
        subtitle.text = "Independent authentication compatibility tests"
        subtitle.font = .systemFont(ofSize: 13)
        subtitle.textAlignment = .center
        subtitle.numberOfLines = 0

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(subtitle)

        for (index, name) in testNames.enumerated() {
            let button = UIButton(type: .system)
            button.tag = index
            button.setTitle(
                "Test \(index + 1): \(name)",
                for: .normal
            )
            button.titleLabel?.font =
                .boldSystemFont(ofSize: 15)

            button.backgroundColor =
                .secondarySystemBackground

            button.layer.cornerRadius = 8

            button.heightAnchor.constraint(
                equalToConstant: 42
            ).isActive = true

            button.addTarget(
                self,
                action: #selector(testPressed(_:)),
                for: .touchUpInside
            )

            testButtons.append(button)
            stack.addArrangedSubview(button)
        }

        copyButton.setTitle(
            "Copy Full Report",
            for: .normal
        )

        copyButton.addTarget(
            self,
            action: #selector(copyReport),
            for: .touchUpInside
        )

        stack.addArrangedSubview(copyButton)

        logView.isEditable = false
        logView.font = .monospacedSystemFont(
            ofSize: 11,
            weight: .regular
        )

        logView.backgroundColor =
            .secondarySystemBackground

        logView.layer.cornerRadius = 10

        stack.addArrangedSubview(logView)

        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 12
            ),
            stack.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -12
            ),
            stack.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 12
            ),
            stack.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -12
            )
        ])

        log("=== AuthSessionTest V2.0 ===")
        log("iOS: \(UIDevice.current.systemVersion)")
        log("Device: \(UIDevice.current.model)")
        log("Bundle: \(Bundle.main.bundleIdentifier ?? "Unknown")")
        log("Website: https://example.com")
        log("Legacy API: AVAILABLE")

        if #available(iOS 17.4, *) {
            log("Modern API: AVAILABLE")
        } else {
            log("Modern API: UNAVAILABLE")
        }

        log("Four independent tests ready")
    }

    private func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"

        let timestamp = formatter.string(from: Date())

        logView.text += "[\(timestamp)] \(message)\n"

        let length = (logView.text as NSString).length

        if length > 0 {
            logView.scrollRangeToVisible(
                NSRange(location: length - 1, length: 1)
            )
        }
    }

    private func setButtonsEnabled(_ enabled: Bool) {
        for button in testButtons {
            button.isEnabled = enabled
            button.alpha = enabled ? 1.0 : 0.5
        }
    }

    @objc private func testPressed(_ sender: UIButton) {
        startTest(index: sender.tag)
    }

    private func startTest(index: Int) {
        guard session == nil else {
            log("Another test is already running")
            return
        }

        guard testNames.indices.contains(index) else {
            log("Invalid test selection")
            return
        }

        guard let url = URL(string: "https://example.com"),
              let window = view.window else {
            log("Test unavailable: missing URL or window")
            return
        }

        let modern = index == 1 || index == 3
        let ephemeral = index == 2 || index == 3

        attempt += 1

        let attemptID = attempt
        let testName = testNames[index]

        log("")
        log("================================")
        log("Attempt: \(attemptID)")
        log("Test: \(testName)")
        log("Application state: \(UIApplication.shared.applicationState.rawValue)")
        log("Window available: YES")
        log("Window is key: \(window.isKeyWindow)")
        log("Main thread: \(Thread.isMainThread)")
        log("Callback scheme: authsessiontest")

        var startTime: TimeInterval = 0

        let completion:
            ASWebAuthenticationSession.CompletionHandler = {
                [weak self] _, error in

                let onMain = Thread.isMainThread
                let completionTime =
                    ProcessInfo.processInfo.systemUptime

                DispatchQueue.main.async {
                    guard let self = self else {
                        return
                    }

                    let elapsed =
                        (completionTime - startTime) * 1000

                    self.log("Completion received")
                    self.log("Attempt: \(attemptID)")
                    self.log("Test: \(testName)")

                    self.log(String(
                        format: "Elapsed: %.1f ms",
                        elapsed
                    ))

                    self.log("Completion on main thread: \(onMain)")

                    if let error = error as NSError? {
                        self.log("Error domain: \(error.domain)")
                        self.log("Error code: \(error.code)")

                        if error.domain ==
                            "com.apple.AuthenticationServices.WebAuthenticationSession" {

                            switch error.code {
                            case 1:
                                self.log("Meaning: CanceledLogin")
                            case 2:
                                self.log("Meaning: PresentationContextNotProvided")
                            case 3:
                                self.log("Meaning: PresentationContextInvalid")
                            default:
                                self.log("Meaning: Other error")
                            }
                        }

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

                    if self.activeAttempt == attemptID {
                        self.session = nil
                        self.activeAttempt = nil
                        self.setButtonsEnabled(true)
                    }

                    self.log("--- Test finished ---")
                }
            }

        let testSession: ASWebAuthenticationSession

        if modern {
            if #available(iOS 17.4, *) {

                testSession = ASWebAuthenticationSession(
                    url: url,
                    callback: .customScheme("authsessiontest"),
                    completionHandler: completion
                )

                log("Initialiser: MODERN callback object")

            } else {
                log("Modern API unavailable")
                return
            }

        } else {

            testSession = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: "authsessiontest",
                completionHandler: completion
            )

            log("Initialiser: LEGACY callbackURLScheme")
        }

        testSession.presentationContextProvider = self

        testSession.prefersEphemeralWebBrowserSession =
            ephemeral

        log("Presentation provider: SET")
        log("Ephemeral session: \(ephemeral ? "YES" : "NO")")

        session = testSession
        activeAttempt = attemptID

        setButtonsEnabled(false)

        startTime = ProcessInfo.processInfo.systemUptime

        log("Calling start()")

        let started = testSession.start()

        log("start() returned: \(started ? "YES" : "NO")")

        if !started {
            session = nil
            activeAttempt = nil
            setButtonsEnabled(true)
            log("Session failed to start")
        }
    }

    func presentationAnchor(
        for session: ASWebAuthenticationSession
    ) -> ASPresentationAnchor {

        log("Presentation anchor requested")
        log("Anchor available: \(view.window != nil)")

        return view.window ?? ASPresentationAnchor()
    }

    @objc private func copyReport() {
        UIPasteboard.general.string = logView.text

        copyButton.setTitle(
            "Copied!",
            for: .normal
        )

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.5
        ) {
            self.copyButton.setTitle(
                "Copy Full Report",
                for: .normal
            )
        }
    }
}
