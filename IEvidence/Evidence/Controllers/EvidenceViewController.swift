
import UIKit
import PhotosUI
import UniformTypeIdentifiers
import CoreLocation
import MapKit

// MARK: - Padded Label

final class PaddedLabel: UILabel {

    private let textInsets = UIEdgeInsets(
        top: 12,
        left: 16,
        bottom: 12,
        right: 16
    )

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: textInsets))
    }

    override func textRect(
        forBounds bounds: CGRect,
        limitedToNumberOfLines numberOfLines: Int
    ) -> CGRect {

        let insetBounds = bounds.inset(by: textInsets)

        let textRect = super.textRect(
            forBounds: insetBounds,
            limitedToNumberOfLines: numberOfLines
        )

        return textRect.inset(
            by: UIEdgeInsets(
                top: -textInsets.top,
                left: -textInsets.left,
                bottom: -textInsets.bottom,
                right: -textInsets.right
            )
        )
    }
}

// MARK: - Evidence View Controller

class EvidenceViewController: UIViewController {

    // MARK: - Properties

    var caseNumber: String = ""

    private var evidenceList: [EvidenceModel] = []

    private let searchController = UISearchController(
        searchResultsController: nil
    )

    private let tableView = UITableView()

    private let headerView = UIView()
    private let headerStack = UIStackView()

    private let summaryLabel = PaddedLabel()
    private let emptyLabel = UILabel()

    private let verifyAllButton = UIButton(type: .system)

    private var isVerifyingAll = false

    private let filterControl = UISegmentedControl(
        items: ["All", "Images", "Videos", "PDFs", "Other"]
    )

    private let reviewFilterLabel = UILabel()

    private let reviewFilterControl = UISegmentedControl(
        items: ["All", "Pending", "In Review", "Verified", "Flagged"]
    )

    private let sortControl = UISegmentedControl(
        items: ["Newest", "Oldest", "A–Z", "Z–A", "Type"]
    )

    private let sortLabel = UILabel()

    private var selectedFilterIndex = 0
    private var selectedReviewFilterIndex = 0
    private var selectedSortIndex = 0

    // MARK: - Location Properties

    private let locationManager = CLLocationManager()

    private var currentLocation: CLLocation?

    private var pendingLocationCompletion:
        ((CLLocation?, String?) -> Void)?

    private var locationRequestID: UUID?

    private var locationTimeoutWorkItem: DispatchWorkItem?

    private let locationRequestTimeout: TimeInterval = 20

    // MARK: - Filtered and Sorted Evidence

    private var displayedEvidence: [EvidenceModel] {

        var results = evidenceList

        switch selectedFilterIndex {

        case 1:
            results = results.filter {
                $0.evidenceType == "Image"
            }

        case 2:
            results = results.filter {
                $0.evidenceType == "Video"
            }

        case 3:
            results = results.filter {
                $0.evidenceType == "PDF Document"
            }

        case 4:
            results = results.filter {
                $0.evidenceType != "Image" &&
                $0.evidenceType != "Video" &&
                $0.evidenceType != "PDF Document"
            }

        default:
            break
        }

        switch selectedReviewFilterIndex {

        case 1:
            results = results.filter {
                $0.currentReviewStatus == "Pending Review"
            }

        case 2:
            results = results.filter {
                $0.currentReviewStatus == "Under Review"
            }

        case 3:
            results = results.filter {
                $0.currentReviewStatus == "Verified"
            }

        case 4:
            results = results.filter {
                $0.currentReviewStatus == "Flagged"
            }

        default:
            break
        }

        if searchController.isActive {

            let searchText = searchController.searchBar.text ?? ""

            if !searchText.isEmpty {

                results = results.filter { evidence in

                    evidence.fileName.localizedCaseInsensitiveContains(searchText) ||
                    evidence.evidenceDescription.localizedCaseInsensitiveContains(searchText) ||
                    evidence.currentReviewStatus.localizedCaseInsensitiveContains(searchText)
                }
            }
        }

        switch selectedSortIndex {

        case 0:
            results.sort {
                $0.dateCollected > $1.dateCollected
            }

        case 1:
            results.sort {
                $0.dateCollected < $1.dateCollected
            }

        case 2:
            results.sort {
                $0.fileName.localizedCaseInsensitiveCompare(
                    $1.fileName
                ) == .orderedAscending
            }

        case 3:
            results.sort {
                $0.fileName.localizedCaseInsensitiveCompare(
                    $1.fileName
                ) == .orderedDescending
            }

        case 4:
            results.sort {

                let typeComparison = $0.evidenceType.localizedCaseInsensitiveCompare(
                    $1.evidenceType
                )

                if typeComparison == .orderedSame {

                    return $0.fileName.localizedCaseInsensitiveCompare(
                        $1.fileName
                    ) == .orderedAscending
                }

                return typeComparison == .orderedAscending
            }

        default:
            break
        }

        return results
    }

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupScreen()
        setupUI()
        setupConstraints()
        setupSearchController()
        setupLocationManager()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        loadEvidence()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        updateTableHeaderHeight()
    }

    deinit {
        locationTimeoutWorkItem?.cancel()
        locationManager.stopUpdatingLocation()
    }

    // MARK: - Screen Setup

    private func setupScreen() {

        view.backgroundColor = .systemGroupedBackground

        title = "Case Evidence"

        let addButton = UIBarButtonItem(
            title: "Add Evidence",
            style: .plain,
            target: self,
            action: #selector(addEvidenceTapped)
        )

        let historyButton = UIBarButtonItem(
            title: "History",
            style: .plain,
            target: self,
            action: #selector(historyTapped)
        )

        let verificationButton = UIBarButtonItem(
            title: "Verification",
            style: .plain,
            target: self,
            action: #selector(verificationHistoryTapped)
        )

        navigationItem.rightBarButtonItems = [
            addButton,
            historyButton,
            verificationButton
        ]
    }

    // MARK: - Location Setup

    private func setupLocationManager() {

        locationManager.delegate = self

        locationManager.desiredAccuracy = kCLLocationAccuracyBest

        locationManager.distanceFilter = kCLDistanceFilterNone

        locationManager.activityType = .other

        locationManager.requestWhenInUseAuthorization()
    }

    // MARK: - Request Fresh Location

    private func requestLocationForEvidence(
        completion: @escaping (CLLocation?, String?) -> Void
    ) {

        guard pendingLocationCompletion == nil else {
            completion(
                nil,
                "A location request is already in progress."
            )
            return
        }

        currentLocation = nil

        pendingLocationCompletion = completion

        locationRequestID = UUID()

        switch locationManager.authorizationStatus {

        case .authorizedWhenInUse, .authorizedAlways:
            startFreshLocationRequest()

        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()

        case .denied:
            finishLocationRequest(
                location: nil,
                errorMessage: "Location permission is denied. Please allow location access in your iPhone Settings."
            )

        case .restricted:
            finishLocationRequest(
                location: nil,
                errorMessage: "Location access is restricted on this device."
            )

        @unknown default:
            finishLocationRequest(
                location: nil,
                errorMessage: "Location permission could not be determined."
            )
        }
    }

    // MARK: - Start Fresh Location Request

    private func startFreshLocationRequest() {

        guard pendingLocationCompletion != nil else {
            return
        }

        guard locationManager.authorizationStatus == .authorizedWhenInUse ||
              locationManager.authorizationStatus == .authorizedAlways else {
            return
        }

        locationTimeoutWorkItem?.cancel()

        let requestID = locationRequestID

        let timeoutWorkItem = DispatchWorkItem { [weak self] in

            guard let self = self,
                  self.locationRequestID == requestID else {
                return
            }

            self.finishLocationRequest(
                location: nil,
                errorMessage: "GPS could not provide a location within 20 seconds. Please try again or save without location."
            )
        }

        locationTimeoutWorkItem = timeoutWorkItem

        DispatchQueue.main.asyncAfter(
            deadline: .now() + locationRequestTimeout,
            execute: timeoutWorkItem
        )

        locationManager.requestLocation()
    }

    // MARK: - Finish Location Request

    private func finishLocationRequest(
        location: CLLocation?,
        errorMessage: String?
    ) {

        locationTimeoutWorkItem?.cancel()
        locationTimeoutWorkItem = nil

        let completion = pendingLocationCompletion

        pendingLocationCompletion = nil
        locationRequestID = nil

        currentLocation = location

        completion?(location, errorMessage)
    }

    // MARK: - UI Setup

    private func setupUI() {

        tableView.translatesAutoresizingMaskIntoConstraints = false

        tableView.delegate = self
        tableView.dataSource = self

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "EvidenceCell"
        )

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = .separator

        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 145
        tableView.isScrollEnabled = true

        tableView.contentInset = UIEdgeInsets(
            top: 4,
            left: 0,
            bottom: 16,
            right: 0
        )

        view.addSubview(tableView)

        // MARK: Header View

        headerView.backgroundColor = .systemGroupedBackground

        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.axis = .vertical
        headerStack.spacing = 12
        headerStack.alignment = .fill

        headerView.addSubview(headerStack)

        NSLayoutConstraint.activate([

            headerStack.topAnchor.constraint(
                equalTo: headerView.topAnchor,
                constant: 12
            ),

            headerStack.leadingAnchor.constraint(
                equalTo: headerView.leadingAnchor,
                constant: 16
            ),

            headerStack.trailingAnchor.constraint(
                equalTo: headerView.trailingAnchor,
                constant: -16
            ),

            headerStack.bottomAnchor.constraint(
                equalTo: headerView.bottomAnchor,
                constant: -12
            )
        ])

        // MARK: Evidence Summary

        summaryLabel.numberOfLines = 0
        summaryLabel.textAlignment = .left

        summaryLabel.font = .systemFont(
            ofSize: 14,
            weight: .medium
        )

        summaryLabel.textColor = .label
        summaryLabel.backgroundColor = .secondarySystemGroupedBackground

        summaryLabel.layer.cornerRadius = 12
        summaryLabel.layer.masksToBounds = true

        headerStack.addArrangedSubview(summaryLabel)

        // MARK: Verify All Evidence Button

        var verifyButtonConfiguration = UIButton.Configuration.filled()

        verifyButtonConfiguration.title = "Verify All Evidence"

        verifyButtonConfiguration.image = UIImage(
            systemName: "checkmark.shield.fill"
        )

        verifyButtonConfiguration.imagePadding = 8
        verifyButtonConfiguration.cornerStyle = .medium

        verifyAllButton.configuration = verifyButtonConfiguration

        verifyAllButton.addTarget(
            self,
            action: #selector(verifyAllEvidenceTapped),
            for: .touchUpInside
        )

        verifyAllButton.heightAnchor.constraint(
            equalToConstant: 48
        ).isActive = true

        headerStack.addArrangedSubview(verifyAllButton)

        // MARK: Evidence Type Filter

        filterControl.selectedSegmentIndex = 0

        filterControl.addTarget(
            self,
            action: #selector(filterChanged),
            for: .valueChanged
        )

        filterControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 13,
                    weight: .semibold
                )
            ],
            for: .normal
        )

        filterControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 13,
                    weight: .bold
                )
            ],
            for: .selected
        )

        headerStack.addArrangedSubview(filterControl)

        filterControl.heightAnchor.constraint(
            equalToConstant: 44
        ).isActive = true

        // MARK: Review Filter Label

        reviewFilterLabel.text = "FILTER BY REVIEW STATUS"

        reviewFilterLabel.font = .systemFont(
            ofSize: 12,
            weight: .bold
        )

        reviewFilterLabel.textColor = .secondaryLabel

        headerStack.addArrangedSubview(reviewFilterLabel)

        // MARK: Review Filter Control

        reviewFilterControl.selectedSegmentIndex = 0

        reviewFilterControl.addTarget(
            self,
            action: #selector(reviewFilterChanged),
            for: .valueChanged
        )

        reviewFilterControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 11,
                    weight: .medium
                )
            ],
            for: .normal
        )

        reviewFilterControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 11,
                    weight: .bold
                )
            ],
            for: .selected
        )

        headerStack.addArrangedSubview(reviewFilterControl)

        reviewFilterControl.heightAnchor.constraint(
            equalToConstant: 38
        ).isActive = true

        // MARK: Sorting Label

        sortLabel.text = "SORT BY"

        sortLabel.font = .systemFont(
            ofSize: 12,
            weight: .bold
        )

        sortLabel.textColor = .secondaryLabel

        headerStack.addArrangedSubview(sortLabel)

        // MARK: Sorting Control

        sortControl.selectedSegmentIndex = 0

        sortControl.addTarget(
            self,
            action: #selector(sortChanged),
            for: .valueChanged
        )

        sortControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 11,
                    weight: .medium
                )
            ],
            for: .normal
        )

        sortControl.setTitleTextAttributes(
            [
                .font: UIFont.systemFont(
                    ofSize: 11,
                    weight: .bold
                )
            ],
            for: .selected
        )

        headerStack.addArrangedSubview(sortControl)

        sortControl.heightAnchor.constraint(
            equalToConstant: 38
        ).isActive = true

        // MARK: Empty State

        emptyLabel.text = "No evidence added yet."
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.font = .systemFont(ofSize: 16)
        emptyLabel.numberOfLines = 0

        tableView.backgroundView = emptyLabel
        tableView.tableHeaderView = headerView
    }

    // MARK: - Constraints

    private func setupConstraints() {

        NSLayoutConstraint.activate([

            tableView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),

            tableView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            tableView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            tableView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            )
        ])
    }

    // MARK: - Update Table Header Height

    private func updateTableHeaderHeight() {

        let headerWidth = tableView.bounds.width

        guard headerWidth > 0 else {
            return
        }

        let targetSize = CGSize(
            width: headerWidth,
            height: UIView.layoutFittingCompressedSize.height
        )

        let fittingSize = headerView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        let newHeight = ceil(fittingSize.height)

        let needsUpdate =
            abs(headerView.frame.height - newHeight) > 0.5 ||
            abs(headerView.frame.width - headerWidth) > 0.5

        guard needsUpdate else {
            return
        }

        headerView.frame = CGRect(
            x: 0,
            y: 0,
            width: headerWidth,
            height: newHeight
        )

        tableView.tableHeaderView = headerView
    }

    // MARK: - Load Evidence

    private func loadEvidence() {

        evidenceList = EvidenceStorage.shared.fetchEvidence(
            for: caseNumber
        )

        updateEvidenceSummary()
        updateEmptyState()

        tableView.reloadData()

        tableView.setNeedsLayout()
        tableView.layoutIfNeeded()

        updateTableHeaderHeight()
    }

    // MARK: - Evidence Collection and Review Summary

    private func updateEvidenceSummary() {

        let totalCount = evidenceList.count

        let imageCount = evidenceList.filter {
            $0.evidenceType == "Image"
        }.count

        let videoCount = evidenceList.filter {
            $0.evidenceType == "Video"
        }.count

        let pdfCount = evidenceList.filter {
            $0.evidenceType == "PDF Document"
        }.count

        let otherCount = totalCount - imageCount - videoCount - pdfCount

        let pendingCount = evidenceList.filter {
            $0.currentReviewStatus == "Pending Review"
        }.count

        let underReviewCount = evidenceList.filter {
            $0.currentReviewStatus == "Under Review"
        }.count

        let reviewVerifiedCount = evidenceList.filter {
            $0.currentReviewStatus == "Verified"
        }.count

        let flaggedCount = evidenceList.filter {
            $0.currentReviewStatus == "Flagged"
        }.count

        let caseRecords = ChainOfCustodyStorage.shared
            .fetchRecords(forCaseNumber: caseNumber)
            .sorted {
                $0.date > $1.date
            }

        var latestVerificationStatus: [UUID: String] = [:]

        for record in caseRecords {

            let isVerificationEvent =
                record.action == "Evidence Integrity Verified" ||
                record.action == "Evidence Integrity Verification Failed"

            guard isVerificationEvent else {
                continue
            }

            if latestVerificationStatus[record.evidenceID] == nil {
                latestVerificationStatus[record.evidenceID] = record.action
            }
        }

        let integrityVerifiedCount = latestVerificationStatus.values.filter {
            $0 == "Evidence Integrity Verified"
        }.count

        let integrityFailedCount = latestVerificationStatus.values.filter {
            $0 == "Evidence Integrity Verification Failed"
        }.count

        let notCheckedCount = max(
            0,
            totalCount - latestVerificationStatus.count
        )

        summaryLabel.text = """

        EVIDENCE COLLECTION SUMMARY

        Total Evidence: \(totalCount)

        Images: \(imageCount)     Videos: \(videoCount)

        PDFs: \(pdfCount)         Other Files: \(otherCount)


        EVIDENCE REVIEW SUMMARY

        Pending Review: \(pendingCount)

        Under Review: \(underReviewCount)

        Verified: \(reviewVerifiedCount)

        Flagged: \(flaggedCount)


        INTEGRITY VERIFICATION SUMMARY

        Integrity Verified: \(integrityVerifiedCount)

        Integrity Failed: \(integrityFailedCount)

        Not Checked: \(notCheckedCount)

        """
    }

    // MARK: - Empty State

    private func updateEmptyState() {

        if evidenceList.isEmpty {

            emptyLabel.text = "No evidence added yet."

        } else if displayedEvidence.isEmpty {

            emptyLabel.text = """

            No Matching Evidence

            Try changing your evidence type filter,
            review status filter, or search.

            """

        } else {

            emptyLabel.text = nil
        }

        emptyLabel.isHidden = !displayedEvidence.isEmpty
    }

    // MARK: - Evidence Type Filter Changed

    @objc private func filterChanged() {

        selectedFilterIndex = filterControl.selectedSegmentIndex

        updateEmptyState()
        tableView.reloadData()
    }

    // MARK: - Review Status Filter Changed

    @objc private func reviewFilterChanged() {

        selectedReviewFilterIndex =
            reviewFilterControl.selectedSegmentIndex

        updateEmptyState()
        tableView.reloadData()
    }

    // MARK: - Sort Changed

    @objc private func sortChanged() {

        selectedSortIndex = sortControl.selectedSegmentIndex

        updateEmptyState()
        tableView.reloadData()
    }

    // MARK: - Open Evidence History

    @objc private func historyTapped() {

        let historyVC = EvidenceHistoryViewController()

        historyVC.caseNumber = caseNumber

        navigationController?.pushViewController(
            historyVC,
            animated: true
        )
    }

    // MARK: - Verify All Evidence

    @objc private func verifyAllEvidenceTapped() {

        guard !evidenceList.isEmpty else {

            showMessage(
                "There is no evidence available to verify."
            )

            return
        }

        guard !isVerifyingAll else {
            return
        }

        startBulkIntegrityVerification()
    }

    // MARK: - Start Bulk Verification

    private func startBulkIntegrityVerification() {

        guard !isVerifyingAll else {
            return
        }

        let evidenceToVerify = evidenceList

        guard !evidenceToVerify.isEmpty else {
            showMessage("No evidence is available.")
            return
        }

        isVerifyingAll = true
        verifyAllButton.isEnabled = false

        var configuration = verifyAllButton.configuration

        configuration?.title = "Verifying Evidence..."

        configuration?.image = UIImage(
            systemName: "hourglass"
        )

        verifyAllButton.configuration = configuration

        DispatchQueue.global(qos: .userInitiated).async {

            var verifiedCount = 0
            var failedCount = 0

            for evidence in evidenceToVerify {

                do {

                    let isValid = try EvidenceStorage.shared.verifyIntegrity(
                        of: evidence
                    )

                    if isValid {

                        verifiedCount += 1

                        ChainOfCustodyStorage.shared.recordEvent(
                            evidence: evidence,
                            action: "Evidence Integrity Verified",
                            performedBy: "Investigator",
                            details: "Evidence integrity was successfully verified during bulk case verification. The calculated SHA-256 hash matched the saved hash."
                        )

                    } else {

                        failedCount += 1

                        ChainOfCustodyStorage.shared.recordEvent(
                            evidence: evidence,
                            action: "Evidence Integrity Verification Failed",
                            performedBy: "Investigator",
                            details: "Evidence failed bulk integrity verification. The calculated SHA-256 hash did not match the saved hash."
                        )
                    }

                } catch {

                    failedCount += 1

                    ChainOfCustodyStorage.shared.recordEvent(
                        evidence: evidence,
                        action: "Evidence Integrity Verification Failed",
                        performedBy: "Investigator",
                        details: "Bulk integrity verification failed: \(error.localizedDescription)"
                    )
                }
            }

            DispatchQueue.main.async {

                self.isVerifyingAll = false
                self.verifyAllButton.isEnabled = true

                var configuration = self.verifyAllButton.configuration

                configuration?.title = "Verify All Evidence"

                configuration?.image = UIImage(
                    systemName: "checkmark.shield.fill"
                )

                self.verifyAllButton.configuration = configuration

                let totalCount = evidenceToVerify.count

                let resultMessage: String

                if failedCount == 0 {

                    resultMessage = """
                    BULK VERIFICATION COMPLETED

                    Total Evidence: \(totalCount)

                    Successfully Verified: \(verifiedCount)

                    Failed Verification: \(failedCount)

                    All evidence files passed integrity verification.
                    """

                } else {

                    resultMessage = """
                    BULK VERIFICATION COMPLETED

                    Total Evidence: \(totalCount)

                    Successfully Verified: \(verifiedCount)

                    Failed Verification: \(failedCount)

                    Some evidence files failed verification. Please inspect those records individually.
                    """
                }

                self.showBulkVerificationResult(
                    title: failedCount == 0
                        ? "Verification Successful"
                        : "Verification Completed with Errors",
                    message: resultMessage
                )
            }
        }
    }

    // MARK: - Bulk Verification Result

    private func showBulkVerificationResult(
        title: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }

    // MARK: - Add Evidence

    @objc private func addEvidenceTapped() {

        let alert = UIAlertController(
            title: "Add Evidence",
            message: "Select the type of evidence you want to import.",
            preferredStyle: .actionSheet
        )

        alert.addAction(
            UIAlertAction(title: "Photo", style: .default) { _ in
                self.openPhotoPicker()
            }
        )

        alert.addAction(
            UIAlertAction(title: "Video", style: .default) { _ in
                self.openVideoPicker()
            }
        )

        alert.addAction(
            UIAlertAction(title: "PDF Document", style: .default) { _ in
                self.openDocumentPicker()
            }
        )

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        if let popover = alert.popoverPresentationController {
            popover.barButtonItem = navigationItem.rightBarButtonItems?.first
        }

        present(alert, animated: true)
    }

    // MARK: - Description Alert

    private func showDescriptionAlert(for fileURL: URL) {

        let alert = UIAlertController(
            title: "Evidence Description",
            message: "Enter a description for this evidence.",
            preferredStyle: .alert
        )

        alert.addTextField { textField in
            textField.placeholder = "Example: Photograph of recovered item"
        }

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel) { _ in
                try? FileManager.default.removeItem(at: fileURL)
            }
        )

        alert.addAction(
            UIAlertAction(title: "Save Evidence", style: .default) {
                [weak self] _ in

                guard let self = self else {
                    try? FileManager.default.removeItem(at: fileURL)
                    return
                }

                let description = alert.textFields?.first?.text?
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ) ?? ""

                guard !description.isEmpty else {

                    try? FileManager.default.removeItem(at: fileURL)

                    self.showMessage(
                        "Please enter an evidence description."
                    )

                    return
                }

                self.saveEvidence(
                    fileURL: fileURL,
                    description: description
                )
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Save Evidence

    private func saveEvidence(
        fileURL: URL,
        description: String
    ) {

        requestLocationForEvidence { [weak self] location, errorMessage in

            guard let self = self else {
                try? FileManager.default.removeItem(at: fileURL)
                return
            }

            if let location = location {

                self.performEvidenceImport(
                    fileURL: fileURL,
                    description: description,
                    location: location
                )

            } else {

                self.showLocationUnavailableAlert(
                    fileURL: fileURL,
                    description: description,
                    message: errorMessage ?? "The current location could not be obtained."
                )
            }
        }
    }

    // MARK: - Location Unavailable Alert

    private func showLocationUnavailableAlert(
        fileURL: URL,
        description: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: "GPS Location Unavailable",
            message: """
            \(message)

            You can retry the location request or save this evidence without GPS coordinates.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Retry GPS", style: .default) {
                [weak self] _ in

                self?.saveEvidence(
                    fileURL: fileURL,
                    description: description
                )
            }
        )

        alert.addAction(
            UIAlertAction(title: "Save Without Location", style: .default) {
                [weak self] _ in

                self?.performEvidenceImport(
                    fileURL: fileURL,
                    description: description,
                    location: nil
                )
            }
        )

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel) { _ in
                try? FileManager.default.removeItem(at: fileURL)
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Import Evidence With Location

    private func performEvidenceImport(
        fileURL: URL,
        description: String,
        location: CLLocation?
    ) {

        defer {
            try? FileManager.default.removeItem(at: fileURL)
        }

        do {

            let evidence = try EvidenceStorage.shared.importEvidenceFile(
                from: fileURL,
                caseNumber: caseNumber,
                description: description,
                latitude: location?.coordinate.latitude,
                longitude: location?.coordinate.longitude,
                horizontalAccuracy: location?.horizontalAccuracy
            )

            ChainOfCustodyStorage.shared.recordEvent(
                evidence: evidence,
                action: "Evidence Added",
                performedBy: "Investigator",
                details: location == nil
                    ? "Evidence was imported into the case without GPS coordinates because location was unavailable."
                    : "Evidence was imported into the case with GPS coordinates."
            )

            print("Evidence hash: \(evidence.sha256Hash)")

            if let location = location {

                print("GPS Latitude: \(location.coordinate.latitude)")
                print("GPS Longitude: \(location.coordinate.longitude)")
                print("GPS Accuracy: \(location.horizontalAccuracy) meters")
            }

            loadEvidence()

            if let location = location {

                showMessage(
                    """
                    Evidence imported successfully.

                    GPS coordinates captured:
                    \(location.coordinate.latitude),
                    \(location.coordinate.longitude)

                    Accuracy: \(Int(location.horizontalAccuracy)) meters
                    """
                )

            } else {

                showMessage(
                    "Evidence imported successfully, but GPS coordinates were not saved."
                )
            }

        } catch {

            showMessage(
                "Could not save evidence: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Alert

    private func showMessage(_ message: String) {

        let alert = UIAlertController(
            title: "iEvidence",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }

    // MARK: - Verification History

    @objc private func verificationHistoryTapped() {

        let historyVC = EvidenceVerificationHistoryViewController()

        historyVC.caseNumber = caseNumber

        navigationController?.pushViewController(
            historyVC,
            animated: true
        )
    }
}

// MARK: - Photo Picker Delegate

extension EvidenceViewController: PHPickerViewControllerDelegate {

    func picker(
        _ picker: PHPickerViewController,
        didFinishPicking results: [PHPickerResult]
    ) {

        picker.dismiss(animated: true)

        guard let result = results.first else {
            return
        }

        let typeIdentifier: String
        let evidenceType: String

        if result.itemProvider.hasItemConformingToTypeIdentifier(
            UTType.image.identifier
        ) {

            typeIdentifier = UTType.image.identifier
            evidenceType = "Image"

        } else if result.itemProvider.hasItemConformingToTypeIdentifier(
            UTType.movie.identifier
        ) {

            typeIdentifier = UTType.movie.identifier
            evidenceType = "Video"

        } else {

            showMessage("Unsupported evidence file.")
            return
        }

        result.itemProvider.loadFileRepresentation(
            forTypeIdentifier: typeIdentifier
        ) { [weak self] url, error in

            guard let self = self else { return }

            if let error = error {

                DispatchQueue.main.async {

                    self.showMessage(
                        "\(evidenceType) import failed: \(error.localizedDescription)"
                    )
                }

                return
            }

            guard let url = url else {

                DispatchQueue.main.async {
                    self.showMessage("Could not access the selected file.")
                }

                return
            }

            let temporaryURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(url.pathExtension)

            do {

                try FileManager.default.copyItem(
                    at: url,
                    to: temporaryURL
                )

                DispatchQueue.main.async {
                    self.showDescriptionAlert(for: temporaryURL)
                }

            } catch {

                DispatchQueue.main.async {

                    self.showMessage(
                        "Could not prepare \(evidenceType.lowercased()): \(error.localizedDescription)"
                    )
                }
            }
        }
    }
}

// MARK: - Document Picker Delegate

extension EvidenceViewController: UIDocumentPickerDelegate {

    func documentPicker(
        _ controller: UIDocumentPickerViewController,
        didPickDocumentsAt urls: [URL]
    ) {

        guard let selectedURL = urls.first else {
            return
        }

        let accessGranted =
            selectedURL.startAccessingSecurityScopedResource()

        defer {

            if accessGranted {
                selectedURL.stopAccessingSecurityScopedResource()
            }
        }

        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(selectedURL.pathExtension)

        do {

            try FileManager.default.copyItem(
                at: selectedURL,
                to: temporaryURL
            )

        } catch {

            let errorAlert = UIAlertController(
                title: "Import Failed",
                message: error.localizedDescription,
                preferredStyle: .alert
            )

            errorAlert.addAction(
                UIAlertAction(title: "OK", style: .default)
            )

            present(errorAlert, animated: true)
            return
        }

        let alert = UIAlertController(
            title: "Evidence Description",
            message: "Enter a description for this PDF.",
            preferredStyle: .alert
        )

        alert.addTextField {
            $0.placeholder = "Enter description"
        }

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel) { _ in
                try? FileManager.default.removeItem(at: temporaryURL)
            }
        )

        alert.addAction(
            UIAlertAction(title: "Save", style: .default) { _ in

                let description = alert.textFields?.first?.text?
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ) ?? ""

                guard !description.isEmpty else {

                    self.showMessage(
                        "Please enter an evidence description."
                    )

                    try? FileManager.default.removeItem(at: temporaryURL)
                    return
                }

                self.saveEvidence(
                    fileURL: temporaryURL,
                    description: description
                )
            }
        )

        present(alert, animated: true)
    }
}

// MARK: - Table View

extension EvidenceViewController:
    UITableViewDataSource,
    UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {

        return displayedEvidence.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "EvidenceCell",
            for: indexPath
        )

        let evidence = displayedEvidence[indexPath.row]

        var content = cell.defaultContentConfiguration()

        switch evidence.evidenceType {

        case "Image":
            content.image = UIImage(systemName: "photo.fill")
            content.imageProperties.tintColor = .systemBlue

        case "Video":
            content.image = UIImage(systemName: "video.fill")
            content.imageProperties.tintColor = .systemPurple

        case "PDF Document":
            content.image = UIImage(systemName: "doc.fill")
            content.imageProperties.tintColor = .systemRed

        default:
            content.image = UIImage(systemName: "doc")
            content.imageProperties.tintColor = .systemOrange
        }

        content.imageProperties.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(
                pointSize: 25,
                weight: .medium
            )

        content.text = evidence.fileName

        content.textProperties.font = .systemFont(
            ofSize: 15,
            weight: .semibold
        )

        content.textProperties.color = .label

        content.secondaryText = """
        \(evidence.evidenceDescription)

        Type: \(evidence.evidenceType)

        Review Status: \(evidence.currentReviewStatus)

        SHA-256: \(evidence.sha256Hash)
        """

        content.secondaryTextProperties.font = .systemFont(
            ofSize: 12,
            weight: .regular
        )

        content.secondaryTextProperties.color = .secondaryLabel
        content.secondaryTextProperties.numberOfLines = 0

        cell.contentConfiguration = content

        cell.backgroundColor = .clear
        cell.contentView.backgroundColor = .clear
        cell.selectionStyle = .default

        cell.layoutMargins = UIEdgeInsets(
            top: 10,
            left: 16,
            bottom: 10,
            right: 16
        )

        let statusColor: UIColor

        switch evidence.currentReviewStatus {

        case "Pending Review":
            statusColor = .systemOrange

        case "Under Review":
            statusColor = .systemBlue

        case "Verified":
            statusColor = .systemGreen

        case "Flagged":
            statusColor = .systemRed

        default:
            statusColor = .secondaryLabel
        }

        let accessoryContainer = UIView(
            frame: CGRect(
                x: 0,
                y: 0,
                width: 38,
                height: 24
            )
        )

        accessoryContainer.backgroundColor = .clear
        accessoryContainer.clipsToBounds = false

        let statusDot = UIView(
            frame: CGRect(
                x: 2,
                y: 7,
                width: 10,
                height: 10
            )
        )

        statusDot.backgroundColor = statusColor
        statusDot.layer.cornerRadius = 5
        statusDot.layer.masksToBounds = true

        accessoryContainer.addSubview(statusDot)

        let arrowImageView = UIImageView(
            frame: CGRect(
                x: 22,
                y: 4,
                width: 12,
                height: 16
            )
        )

        arrowImageView.image = UIImage(
            systemName: "chevron.right"
        )

        arrowImageView.tintColor = .tertiaryLabel
        arrowImageView.contentMode = .scaleAspectFit

        accessoryContainer.addSubview(arrowImageView)

        cell.accessoryType = .none
        cell.accessoryView = accessoryContainer

        return cell
    }

    // MARK: - Evidence Selection

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        tableView.deselectRow(at: indexPath, animated: true)

        let selectedEvidence = displayedEvidence[indexPath.row]

        BiometricAuth.shared.authenticate { [weak self] success, error in

            guard let self = self else { return }

            guard success else {

                let alert = UIAlertController(
                    title: "Authentication Failed",
                    message: error ?? "You are not authorized to access this evidence.",
                    preferredStyle: .alert
                )

                alert.addAction(
                    UIAlertAction(title: "OK", style: .default)
                )

                self.present(alert, animated: true)

                return
            }

            let detailVC = EvidenceDetailViewController()

            detailVC.evidence = selectedEvidence

            self.navigationController?.pushViewController(
                detailVC,
                animated: true
            )
        }
    }
}

// MARK: - Search

extension EvidenceViewController: UISearchResultsUpdating {

    func updateSearchResults(
        for searchController: UISearchController
    ) {

        updateEmptyState()
        tableView.reloadData()
    }
}

// MARK: - Search Controller and Pickers

extension EvidenceViewController {

    private func setupSearchController() {

        searchController.searchResultsUpdater = self

        searchController.obscuresBackgroundDuringPresentation = false

        searchController.searchBar.placeholder = "Search evidence..."

        navigationItem.searchController = searchController

        navigationItem.hidesSearchBarWhenScrolling = false

        definesPresentationContext = true
    }

    // MARK: - Photo Picker

    private func openPhotoPicker() {

        var configuration = PHPickerConfiguration(
            photoLibrary: .shared()
        )

        configuration.filter = .images
        configuration.selectionLimit = 1

        let picker = PHPickerViewController(
            configuration: configuration
        )

        picker.delegate = self

        present(picker, animated: true)
    }

    // MARK: - Video Picker

    private func openVideoPicker() {

        var configuration = PHPickerConfiguration(
            photoLibrary: .shared()
        )

        configuration.filter = .videos
        configuration.selectionLimit = 1

        let picker = PHPickerViewController(
            configuration: configuration
        )

        picker.delegate = self

        present(picker, animated: true)
    }

    // MARK: - Document Picker

    private func openDocumentPicker() {

        let documentPicker = UIDocumentPickerViewController(
            forOpeningContentTypes: [.pdf],
            asCopy: true
        )

        documentPicker.delegate = self
        documentPicker.allowsMultipleSelection = false

        present(documentPicker, animated: true)
    }
}

// MARK: - Location Manager Delegate

extension EvidenceViewController: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {

        switch manager.authorizationStatus {

        case .authorizedWhenInUse, .authorizedAlways:

            if pendingLocationCompletion != nil {
                startFreshLocationRequest()
            }

        case .denied:

            if pendingLocationCompletion != nil {

                finishLocationRequest(
                    location: nil,
                    errorMessage: "Location permission is denied. Please enable it in Settings."
                )
            }

            print("Location permission denied")

        case .restricted:

            if pendingLocationCompletion != nil {

                finishLocationRequest(
                    location: nil,
                    errorMessage: "Location access is restricted on this device."
                )
            }

        case .notDetermined:
            break

        @unknown default:
            break
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {

        guard pendingLocationCompletion != nil else {
            return
        }

        let now = Date()

        let validLocation = locations.last { location in

            let locationAge = now.timeIntervalSince(
                location.timestamp
            )

            return location.horizontalAccuracy >= 0 &&
                   locationAge >= -5 &&
                   locationAge <= 30
        }

        guard let location = validLocation else {

            finishLocationRequest(
                location: nil,
                errorMessage: "The GPS returned an outdated or invalid location. Please retry."
            )

            return
        }

        print("GPS Latitude: \(location.coordinate.latitude)")
        print("GPS Longitude: \(location.coordinate.longitude)")
        print("GPS Accuracy: \(location.horizontalAccuracy) meters")

        finishLocationRequest(
            location: location,
            errorMessage: nil
        )
    }

    func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {

        print("Location error: \(error.localizedDescription)")

        finishLocationRequest(
            location: nil,
            errorMessage: error.localizedDescription
        )
    }
}
