
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    
    private var captureObserver: NSObjectProtocol?
    private var isShowingCaptureWarning = false
    private var screenshotObserver: NSObjectProtocol?

    private var requiresAuthentication = false
    private var isAuthenticating = false

    private var lockView: UIView?
    private var lockMessageLabel = UILabel()
    private var unlockButton = UIButton(type: .system)

    // MARK: - Scene Lifecycle

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {

        guard let _ = (scene as? UIWindowScene) else { return }

        // Detect screenshots
        screenshotObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.userDidTakeScreenshotNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.showScreenshotWarning()
        }
        captureObserver = NotificationCenter.default.addObserver(
            forName: UIScreen.capturedDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.checkScreenCaptureStatus()
        }
        DispatchQueue.main.async { [weak self] in
            self?.checkScreenCaptureStatus()
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {

        // Remove screenshot observer
        if let observer = screenshotObserver {
            NotificationCenter.default.removeObserver(observer)
            screenshotObserver = nil
        }
        if let observer = captureObserver {
            NotificationCenter.default.removeObserver(observer)
            captureObserver = nil
        }
    }

    func sceneDidBecomeActive(_ scene: UIScene) {

        if requiresAuthentication {
            authenticateToUnlock()
        } else {
            lockView?.removeFromSuperview()
            lockView = nil
        }
    }
    
    func sceneWillResignActive(_ scene: UIScene) {
        // Do not lock the app during temporary interruptions.
    }

    func sceneWillEnterForeground(_ scene: UIScene) {

        // App is returning to foreground
    }

    func sceneDidEnterBackground(_ scene: UIScene) {

        requiresAuthentication = true
        showLockScreen()
    }

    // MARK: - Lock Screen

    private func showLockScreen() {

        guard let window = window else { return }
        guard lockView == nil else { return }

        let overlay = UIView(frame: window.bounds)

        overlay.backgroundColor = .systemBackground

        overlay.autoresizingMask = [
            .flexibleWidth,
            .flexibleHeight
        ]

        lockMessageLabel.text = "iEvidence is Locked"
        lockMessageLabel.font = .boldSystemFont(ofSize: 24)
        lockMessageLabel.textAlignment = .center
        lockMessageLabel.numberOfLines = 0

        lockMessageLabel.translatesAutoresizingMaskIntoConstraints = false

        unlockButton.setTitle(
            "Unlock with Face ID / Passcode",
            for: .normal
        )

        unlockButton.titleLabel?.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        unlockButton.translatesAutoresizingMaskIntoConstraints = false

        unlockButton.addTarget(
            self,
            action: #selector(unlockTapped),
            for: .touchUpInside
        )

        overlay.addSubview(lockMessageLabel)
        overlay.addSubview(unlockButton)

        NSLayoutConstraint.activate([

            lockMessageLabel.centerXAnchor.constraint(
                equalTo: overlay.centerXAnchor
            ),

            lockMessageLabel.centerYAnchor.constraint(
                equalTo: overlay.centerYAnchor,
                constant: -30
            ),

            lockMessageLabel.leadingAnchor.constraint(
                greaterThanOrEqualTo: overlay.leadingAnchor,
                constant: 20
            ),

            lockMessageLabel.trailingAnchor.constraint(
                lessThanOrEqualTo: overlay.trailingAnchor,
                constant: -20
            ),

            unlockButton.topAnchor.constraint(
                equalTo: lockMessageLabel.bottomAnchor,
                constant: 25
            ),

            unlockButton.centerXAnchor.constraint(
                equalTo: overlay.centerXAnchor
            )
        ])

        window.addSubview(overlay)

        lockView = overlay
    }

    // MARK: - Authentication

    @objc private func unlockTapped() {
        authenticateToUnlock()
    }

    private func authenticateToUnlock() {

        guard requiresAuthentication else { return }
        guard !isAuthenticating else { return }

        isAuthenticating = true

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            self.isAuthenticating = false

            if success {

                self.requiresAuthentication = false

                self.lockView?.removeFromSuperview()
                self.lockView = nil

            } else {

                self.lockMessageLabel.text =
                    error ?? "Authentication failed. Please try again."

                self.unlockButton.setTitle(
                    "Try Again",
                    for: .normal
                )
            }
        }
    }

    // MARK: - Screenshot Protection

    private func showScreenshotWarning() {

        guard let rootVC = window?.rootViewController else {
            return
        }

        var topVC = rootVC

        while let presentedVC = topVC.presentedViewController {
            topVC = presentedVC
        }

        // Avoid showing an alert over the lock screen
        guard lockView == nil else { return }

        let alert = UIAlertController(
            title: "Security Warning",
            message: """
            A screenshot of iEvidence was detected.

            Confidential evidence should not be captured or shared without authorization.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        if topVC.presentedViewController == nil {
            topVC.present(alert, animated: true)
        }
    }
    private func checkScreenCaptureStatus() {
        guard let screen = window?.windowScene?.screen else {
            return
        }

        if screen.isCaptured {
            showCaptureWarning()
        }
    }

    private func showCaptureWarning() {
        guard !isShowingCaptureWarning else {
            return
        }

        guard let rootVC = window?.rootViewController else {
            return
        }

        var topVC = rootVC

        while let presentedVC = topVC.presentedViewController {
            topVC = presentedVC
        }

        guard topVC.presentedViewController == nil else {
            return
        }

        isShowingCaptureWarning = true

        let alert = UIAlertController(
            title: "Security Warning",
            message: """
            Screen recording or mirroring has been detected.

            Sensitive evidence may be exposed.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                self?.isShowingCaptureWarning = false
            }
        )

        topVC.present(alert, animated: true)
    }
}
