
import UIKit
import PDFKit

final class EvidenceVerificationReportsViewController: UIViewController {

    // MARK: - Models

    private struct ReportItem {
        let url: URL
        let creationDate: Date
        let reportType: ReportType
        let reportID: String

        var fileName: String {
            url.deletingPathExtension().lastPathComponent
        }
    }

    private enum ReportType {
        case history
        case statistics
    }

    private enum ReportFilter: Int {
        case all
        case history
        case statistics
    }

    private enum ReportDateFilter: Int {
        case allDates
        case today
        case last7Days
        case last30Days
    }

    private enum ReportSortOption {
        case newestFirst
        case oldestFirst
        case nameAscending
        case nameDescending
    }

    // MARK: - Properties

    var caseNumber: String = ""

    private var reports: [ReportItem] = []
    private var filteredReports: [ReportItem] = []

    private var selectedReportFilter: ReportFilter = .all
    private var selectedDateFilter: ReportDateFilter = .allDates
    private var selectedSortOption: ReportSortOption = .newestFirst

    private var isSelectionMode = false
    private var selectedReportPaths = Set<String>()

    private var isExportingReports = false

    private let tableView = UITableView()
    private let emptyLabel = UILabel()

    private var tableViewBottomConstraint: NSLayoutConstraint!
    private var selectionTableBottomConstraint: NSLayoutConstraint!

    private let thumbnailCache = NSCache<NSString, UIImage>()

    private let thumbnailSize = CGSize(
        width: 76,
        height: 96
    )

    // MARK: - Summary Header

    private let summaryHeaderView = UIView()

    private let summaryTitleLabel = UILabel()
    private let totalReportsValueLabel = UILabel()
    private let latestReportValueLabel = UILabel()
    private let storageSizeValueLabel = UILabel()

    // MARK: - Filters

    private let filterControl = UISegmentedControl(
        items: ["All", "History", "Statistics"]
    )

    private let dateFilterControl = UISegmentedControl(
        items: ["All Dates", "Today", "7 Days", "30 Days"]
    )

    // MARK: - Search

    private let searchController = UISearchController(
        searchResultsController: nil
    )

    private var searchText: String {
        searchController.searchBar.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    // MARK: - Date Formatter

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    // MARK: - Scrollable Selection Toolbar

    private let selectionToolbarScrollView = UIScrollView()
    private let selectionToolbarStack = UIStackView()

    private var selectionToolbarBottomConstraint: NSLayoutConstraint!
    private var selectionToolbarHeightConstraint: NSLayoutConstraint!

    private lazy var selectAllActionButton = makeToolbarButton(
        title: "Select All",
        image: "checkmark.circle",
        color: .systemBlue,
        action: #selector(selectAllReports)
    )

    private lazy var deleteActionButton = makeToolbarButton(
        title: "Delete (0)",
        image: "trash",
        color: .systemRed,
        action: #selector(confirmDeleteSelectedReports)
    )

    private lazy var zipActionButton = makeToolbarButton(
        title: "Export ZIP (0)",
        image: "archivebox",
        color: .systemBlue,
        action: #selector(exportSelectedReportsAsZIP)
    )

    private lazy var shareActionButton = makeToolbarButton(
        title: "Share (0)",
        image: "square.and.arrow.up",
        color: .systemGreen,
        action: #selector(shareSelectedReports)
    )

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Verification Reports"
        view.backgroundColor = .systemGroupedBackground

        // Keep the navigation Back button beside the Select button.
        navigationItem.leftItemsSupplementBackButton = true
        setupSearchController()
        setupSortMenu()
        setupSelectionButton()

        setupFilterControl()
        setupDateFilterControl()

        setupScrollableSelectionToolbar()
        setupTableView()

        setupSummaryHeader()
        setupEmptyLabel()

        loadReports()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadReports()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        if isMovingFromParent ||
            isBeingDismissed ||
            navigationController?.isBeingDismissed == true {

            if isSelectionMode {
                cancelSelectionMode()
            }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        if summaryHeaderView.frame.width != tableView.bounds.width {

            summaryHeaderView.frame = CGRect(
                x: 0,
                y: 0,
                width: tableView.bounds.width,
                height: 150
            )

            tableView.tableHeaderView = summaryHeaderView
        }
    }

    // MARK: - Search Setup

    private func setupSearchController() {

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false

        searchController.searchBar.placeholder =
            "Search by name, ID, case or type"

        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false

        definesPresentationContext = true
    }

    // MARK: - Search Filtering

    private func updateSearchResults() {

        let calendar = Calendar.current
        let now = Date()

        filteredReports = reports.filter { report in

            let matchesSearch: Bool

            if searchText.isEmpty {
                matchesSearch = true
            } else {

                let fields = [
                    report.fileName,
                    report.reportID,
                    caseNumber,
                    report.reportType == .history
                        ? "History Report"
                        : "Statistics Report"
                ]

                matchesSearch = fields.contains {
                    $0.localizedCaseInsensitiveContains(searchText)
                }
            }

            let matchesType: Bool

            switch selectedReportFilter {

            case .all:
                matchesType = true

            case .history:
                matchesType = report.reportType == .history

            case .statistics:
                matchesType = report.reportType == .statistics
            }

            let matchesDate: Bool

            switch selectedDateFilter {

            case .allDates:
                matchesDate = true

            case .today:

                if let interval = calendar.dateInterval(
                    of: .day,
                    for: now
                ) {

                    matchesDate =
                        report.creationDate >= interval.start &&
                        report.creationDate < interval.end

                } else {
                    matchesDate = false
                }

            case .last7Days:

                if let start = calendar.date(
                    byAdding: .day,
                    value: -7,
                    to: now
                ) {
                    matchesDate = report.creationDate >= start
                } else {
                    matchesDate = false
                }

            case .last30Days:

                if let start = calendar.date(
                    byAdding: .day,
                    value: -30,
                    to: now
                ) {
                    matchesDate = report.creationDate >= start
                } else {
                    matchesDate = false
                }
            }

            return matchesSearch && matchesType && matchesDate
        }

        updateReportSummary()
        tableView.reloadData()
        updateEmptyState()

        if isSelectionMode {
            restoreSelectedRows()
            updateSelectionToolbar()
        }
    }

    // MARK: - Report ID

    private func extractReportID(from pdfText: String) -> String {

        let lines = pdfText.components(separatedBy: .newlines)

        for (index, line) in lines.enumerated() {

            let trimmed = line.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard trimmed.localizedCaseInsensitiveContains("Report ID")
            else {
                continue
            }

            if let separator = trimmed.firstIndex(of: ":") {

                let value = String(
                    trimmed[trimmed.index(after: separator)...]
                )
                .trimmingCharacters(in: .whitespacesAndNewlines)

                if !value.isEmpty {
                    return value
                }
            }

            if lines.indices.contains(index + 1) {

                let nextLine = lines[index + 1].trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

                if !nextLine.isEmpty {
                    return nextLine
                }
            }
        }

        return "Not available"
    }

    // MARK: - Report Type

    private func detectReportType(
        from url: URL,
        pdfText: String
    ) -> ReportType {

        let name = url.deletingPathExtension()
            .lastPathComponent.lowercased()

        let text = pdfText.lowercased()

        let isStatistics =
            name.contains("statistics") ||
            text.contains("verification statistics") ||
            text.contains("success rate") ||
            text.contains("total records")

        return isStatistics ? .statistics : .history
    }

    // MARK: - PDF Validation

    private func isPreviewAvailable(for report: ReportItem) -> Bool {

        guard
            FileManager.default.fileExists(atPath: report.url.path),
            let document = PDFDocument(url: report.url)
        else {
            return false
        }

        return document.pageCount > 0
    }

    private func previewStatusText(for report: ReportItem) -> String {

        return isPreviewAvailable(for: report)
            ? "Preview Available"
            : "Preview Unavailable"
    }

    // MARK: - PDF Thumbnail

    private func thumbnail(for report: ReportItem) -> UIImage? {

        let key = report.url.path as NSString

        if let cached = thumbnailCache.object(forKey: key) {
            return cached
        }

        guard
            isPreviewAvailable(for: report),
            let document = PDFDocument(url: report.url),
            let page = document.page(at: 0)
        else {
            return nil
        }

        let image = page.thumbnail(
            of: thumbnailSize,
            for: .mediaBox
        )

        thumbnailCache.setObject(image, forKey: key)

        return image
    }

    // MARK: - Selection Button

    private func setupSelectionButton() {

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "Select",
            style: .plain,
            target: self,
            action: #selector(startSelectionMode)
        )
    }

    // MARK: - Create Toolbar Button

    private func makeToolbarButton(
        title: String,
        image: String,
        color: UIColor,
        action: Selector
    ) -> UIButton {

        var configuration = UIButton.Configuration.filled()

        configuration.title = title
        configuration.image = UIImage(systemName: image)
        configuration.imagePadding = 7
        configuration.baseBackgroundColor = color
        configuration.baseForegroundColor = .white
        configuration.cornerStyle = .medium

        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: 10,
            leading: 14,
            bottom: 10,
            trailing: 14
        )

        let button = UIButton(configuration: configuration)

        button.titleLabel?.font = .systemFont(
            ofSize: 14,
            weight: .semibold
        )

        button.addTarget(
            self,
            action: action,
            for: .touchUpInside
        )

        button.setContentHuggingPriority(
            .required,
            for: .horizontal
        )

        button.setContentCompressionResistancePriority(
            .required,
            for: .horizontal
        )

        return button
    }

    // MARK: - Setup Scrollable Toolbar

    private func setupScrollableSelectionToolbar() {

        selectionToolbarScrollView.translatesAutoresizingMaskIntoConstraints = false
        selectionToolbarScrollView.showsHorizontalScrollIndicator = true
        selectionToolbarScrollView.alwaysBounceHorizontal = true
        selectionToolbarScrollView.backgroundColor = .secondarySystemBackground
        selectionToolbarScrollView.contentInsetAdjustmentBehavior = .never

        selectionToolbarStack.translatesAutoresizingMaskIntoConstraints = false
        selectionToolbarStack.axis = .horizontal
        selectionToolbarStack.alignment = .center
        selectionToolbarStack.distribution = .fill
        selectionToolbarStack.spacing = 12

        view.addSubview(selectionToolbarScrollView)

        selectionToolbarScrollView.addSubview(
            selectionToolbarStack
        )

        selectionToolbarStack.addArrangedSubview(selectAllActionButton)
        selectionToolbarStack.addArrangedSubview(deleteActionButton)
        selectionToolbarStack.addArrangedSubview(zipActionButton)
        selectionToolbarStack.addArrangedSubview(shareActionButton)

        selectionToolbarHeightConstraint =
            selectionToolbarScrollView.heightAnchor.constraint(
                equalToConstant: 64
            )

        selectionToolbarBottomConstraint =
            selectionToolbarScrollView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            )

        NSLayoutConstraint.activate([

            selectionToolbarScrollView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            selectionToolbarScrollView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            selectionToolbarBottomConstraint,
            selectionToolbarHeightConstraint,

            selectionToolbarStack.leadingAnchor.constraint(
                equalTo: selectionToolbarScrollView.contentLayoutGuide.leadingAnchor,
                constant: 12
            ),

            selectionToolbarStack.trailingAnchor.constraint(
                equalTo: selectionToolbarScrollView.contentLayoutGuide.trailingAnchor,
                constant: -12
            ),

            selectionToolbarStack.topAnchor.constraint(
                equalTo: selectionToolbarScrollView.contentLayoutGuide.topAnchor,
                constant: 6
            ),

            selectionToolbarStack.bottomAnchor.constraint(
                equalTo: selectionToolbarScrollView.contentLayoutGuide.bottomAnchor,
                constant: -6
            ),

            selectionToolbarStack.heightAnchor.constraint(
                equalTo: selectionToolbarScrollView.frameLayoutGuide.heightAnchor,
                constant: -12
            )
        ])

        selectionToolbarScrollView.isHidden = true
    }

    // MARK: - Selection Mode

    @objc private func startSelectionMode() {

        guard !filteredReports.isEmpty else {

            showAlert(
                title: "No Reports",
                message: "There are no reports available to select."
            )

            return
        }

        isSelectionMode = true
        selectedReportPaths.removeAll()

        tableView.allowsMultipleSelectionDuringEditing = true
        tableView.setEditing(true, animated: true)

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "Cancel",
            style: .plain,
            target: self,
            action: #selector(cancelSelectionMode)
        )

        selectionToolbarScrollView.isHidden = false

        tableViewBottomConstraint.isActive = false
        selectionTableBottomConstraint.isActive = true

        updateSelectionToolbar()
        tableView.reloadData()
    }

    // MARK: - Cancel Selection Mode

    @objc private func cancelSelectionMode() {

        isSelectionMode = false
        selectedReportPaths.removeAll()

        tableView.setEditing(false, animated: true)
        tableView.allowsMultipleSelectionDuringEditing = false

        selectionToolbarScrollView.isHidden = true

        selectionTableBottomConstraint.isActive = false
        tableViewBottomConstraint.isActive = true

        setupSelectionButton()

        tableView.reloadData()
        view.layoutIfNeeded()
    }

    // MARK: - Update Selection Toolbar

    private func updateSelectionToolbar() {

        let visiblePaths = Set(
            filteredReports.map { $0.url.path }
        )

        let allSelected =
            !visiblePaths.isEmpty &&
            visiblePaths.isSubset(of: selectedReportPaths)

        let count = selectedReportPaths.count

        selectAllActionButton.setTitle(
            allSelected ? "Deselect All" : "Select All",
            for: .normal
        )

        deleteActionButton.setTitle(
            "Delete (\(count))",
            for: .normal
        )

        zipActionButton.setTitle(
            "Export ZIP (\(count))",
            for: .normal
        )

        shareActionButton.setTitle(
            "Share (\(count))",
            for: .normal
        )

        deleteActionButton.isEnabled = count > 0
        zipActionButton.isEnabled = count > 0 && !isExportingReports
        shareActionButton.isEnabled = count > 0

        deleteActionButton.alpha = count > 0 ? 1 : 0.5
        zipActionButton.alpha = count > 0 ? 1 : 0.5
        shareActionButton.alpha = count > 0 ? 1 : 0.5

        selectionToolbarScrollView.isHidden = !isSelectionMode
        selectionToolbarStack.layoutIfNeeded()
    }

    // MARK: - Select All / Deselect All

    @objc private func selectAllReports() {

        let visiblePaths = Set(
            filteredReports.map { $0.url.path }
        )

        guard !visiblePaths.isEmpty else {
            return
        }

        if visiblePaths.isSubset(of: selectedReportPaths) {
            selectedReportPaths.subtract(visiblePaths)
        } else {
            selectedReportPaths.formUnion(visiblePaths)
        }

        tableView.reloadData()
        restoreSelectedRows()
        updateSelectionToolbar()
    }

    // MARK: - Restore Selected Rows

    private func restoreSelectedRows() {

        guard isSelectionMode else {
            return
        }

        for (index, report) in filteredReports.enumerated() {

            guard selectedReportPaths.contains(report.url.path) else {
                continue
            }

            tableView.selectRow(
                at: IndexPath(row: index, section: 0),
                animated: false,
                scrollPosition: .none
            )
        }
    }

    // MARK: - Bulk Delete

    @objc private func confirmDeleteSelectedReports() {

        let selectedReports = reports.filter {
            selectedReportPaths.contains($0.url.path)
        }

        guard !selectedReports.isEmpty else {

            showAlert(
                title: "No Reports Selected",
                message: "Please select at least one report."
            )

            return
        }

        let alert = UIAlertController(
            title: "Delete Selected Reports?",
            message: """
            Are you sure you want to permanently delete
            \(selectedReports.count) selected report(s)?

            This action cannot be undone.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(
                title: "Delete",
                style: .destructive
            ) { [weak self] _ in

                self?.deleteSelectedReports(selectedReports)
            }
        )

        present(alert, animated: true)
    }

    private func deleteSelectedReports(
        _ selectedReports: [ReportItem]
    ) {

        var deletedCount = 0
        var failedNames: [String] = []

        for report in selectedReports {

            do {

                try FileManager.default.removeItem(at: report.url)

                thumbnailCache.removeObject(
                    forKey: report.url.path as NSString
                )

                selectedReportPaths.remove(report.url.path)

                deletedCount += 1

            } catch {

                failedNames.append(report.fileName)
                print("Delete failed: \(error)")
            }
        }

        cancelSelectionMode()
        loadReports()

        if failedNames.isEmpty {

            showAlert(
                title: "Reports Deleted",
                message: "\(deletedCount) report(s) were deleted successfully."
            )

        } else {

            showAlert(
                title: "Deletion Partially Completed",
                message: """
                Successfully deleted: \(deletedCount)
                Failed to delete: \(failedNames.count)

                \(failedNames.prefix(5).joined(separator: "\n"))
                """
            )
        }
    }

    // MARK: - Bulk Share

    @objc private func shareSelectedReports() {

        let selected = reports.filter {
            selectedReportPaths.contains($0.url.path)
        }

        let validURLs = selected.compactMap { report -> URL? in
            return isPreviewAvailable(for: report) ? report.url : nil
        }

        guard !validURLs.isEmpty else {

            showAlert(
                title: "No Valid Reports",
                message: "The selected reports are missing or invalid."
            )

            loadReports()
            return
        }

        let activity = UIActivityViewController(
            activityItems: validURLs,
            applicationActivities: nil
        )

        configurePopover(for: activity)

        activity.completionWithItemsHandler = {
            [weak self] _, completed, _, error in

            guard let self else {
                return
            }

            if let error {

                self.showAlert(
                    title: "Sharing Failed",
                    message: error.localizedDescription
                )

            } else if completed {

                self.showAlert(
                    title: "Reports Shared",
                    message: "\(validURLs.count) report(s) were shared."
                )
            }

            self.cancelSelectionMode()
        }

        present(activity, animated: true)
    }

    // MARK: - Export Selected Reports as ZIP

    @objc private func exportSelectedReportsAsZIP() {

        guard !isExportingReports else {
            return
        }

        let selectedReports = reports.filter {
            selectedReportPaths.contains($0.url.path)
        }

        let validURLs = selectedReports.compactMap { report -> URL? in

            guard isPreviewAvailable(for: report) else {
                return nil
            }

            return report.url
        }

        guard !validURLs.isEmpty else {

            showAlert(
                title: "No Valid Reports",
                message: "The selected reports are missing or invalid."
            )

            loadReports()
            return
        }

        let invalidCount = selectedReports.count - validURLs.count

        let confirmationMessage: String

        if invalidCount > 0 {

            confirmationMessage = """
            Export \(validURLs.count) valid PDF report(s) into a ZIP archive?

            \(invalidCount) invalid report(s) will be skipped.
            """

        } else {

            confirmationMessage = """
            Export \(validURLs.count) selected PDF report(s) into a ZIP archive?
            """
        }

        let alert = UIAlertController(
            title: "Export Selected Reports",
            message: confirmationMessage,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(
                title: "Export ZIP",
                style: .default
            ) { [weak self] _ in

                self?.createSelectedReportsZIP(
                    from: validURLs
                )
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Create Selected ZIP

    private func createSelectedReportsZIP(from fileURLs: [URL]) {

        guard !isExportingReports else {
            return
        }

        isExportingReports = true
        updateSelectionToolbar()

        navigationItem.rightBarButtonItem?.isEnabled = false

        DispatchQueue.global(qos: .userInitiated).async {

            do {

                let archiveURL =
                    try ReportZIPArchiveManager.createArchive(
                        from: fileURLs,
                        caseNumber: self.caseNumber
                    )

                DispatchQueue.main.async {

                    self.isExportingReports = false

                    self.navigationItem.rightBarButtonItem?.isEnabled = true

                    self.updateSelectionToolbar()
                    
                    let record = ReportZIPExportRecord(
                        zipFileName: archiveURL.lastPathComponent,
                        caseNumber: self.caseNumber,
                        reportCount: fileURLs.count,
                        exportType: "Selected Reports"
                    )

                    ReportZIPExportHistoryManager.shared.saveRecord(record)

                    self.shareSelectedZIP(
                        archiveURL,
                        reportCount: fileURLs.count
                    )
                }

            } catch {

                DispatchQueue.main.async {

                    self.isExportingReports = false

                    self.navigationItem.rightBarButtonItem?.isEnabled = true

                    self.updateSelectionToolbar()

                    self.showAlert(
                        title: "ZIP Export Failed",
                        message: error.localizedDescription
                    )
                }
            }
        }
    }

    // MARK: - Share Selected ZIP

    private func shareSelectedZIP(
        _ archiveURL: URL,
        reportCount: Int
    ) {

        guard FileManager.default.fileExists(
            atPath: archiveURL.path
        ) else {

            showAlert(
                title: "Export Failed",
                message: "The ZIP archive could not be found."
            )

            return
        }

        let activity = UIActivityViewController(
            activityItems: [archiveURL],
            applicationActivities: nil
        )

        configurePopover(for: activity)

        activity.completionWithItemsHandler = {
            [weak self] _, completed, _, error in

            try? FileManager.default.removeItem(at: archiveURL)

            guard let self else {
                return
            }

            if let error {

                self.showAlert(
                    title: "Sharing Failed",
                    message: error.localizedDescription
                )

            } else if completed {

                self.showAlert(
                    title: "ZIP Export Successful",
                    message: """
                    \(reportCount) selected report(s) were exported successfully.
                    """
                )
            }
        }

        present(activity, animated: true)
    }

    // MARK: - Export All Reports as ZIP

    private func exportAllReportsAsZIP() {

        guard !isExportingReports else {
            return
        }

        guard !reports.isEmpty else {

            showAlert(
                title: "No Reports",
                message: "There are no PDF reports available to export."
            )

            return
        }

        let urls = reports.compactMap { report -> URL? in
            isPreviewAvailable(for: report) ? report.url : nil
        }

        guard !urls.isEmpty else {

            showAlert(
                title: "No Valid Reports",
                message: "No valid PDF reports are available."
            )

            return
        }

        createAllReportsZIP(from: urls)
    }

    private func createAllReportsZIP(from fileURLs: [URL]) {

        isExportingReports = true
        navigationItem.rightBarButtonItem?.isEnabled = false

        DispatchQueue.global(qos: .userInitiated).async {

            do {

                let archiveURL =
                    try ReportZIPArchiveManager.createArchive(
                        from: fileURLs,
                        caseNumber: self.caseNumber
                    )

                DispatchQueue.main.async {

                    self.isExportingReports = false

                    self.navigationItem.rightBarButtonItem?.isEnabled = true
                    
                    let record = ReportZIPExportRecord(
                        zipFileName: archiveURL.lastPathComponent,
                        caseNumber: self.caseNumber,
                        reportCount: fileURLs.count,
                        exportType: "All Reports"
                    )

                    ReportZIPExportHistoryManager.shared.saveRecord(record)

                    self.shareAllReportsZIP(
                        archiveURL,
                        reportCount: fileURLs.count
                    )
                }

            } catch {

                DispatchQueue.main.async {

                    self.isExportingReports = false

                    self.navigationItem.rightBarButtonItem?.isEnabled = true

                    self.showAlert(
                        title: "Export Failed",
                        message: error.localizedDescription
                    )
                }
            }
        }
    }

    // MARK: - Share All Reports ZIP

    private func shareAllReportsZIP(
        _ archiveURL: URL,
        reportCount: Int
    ) {

        let activity = UIActivityViewController(
            activityItems: [archiveURL],
            applicationActivities: nil
        )

        configurePopover(for: activity)

        activity.completionWithItemsHandler = {
            [weak self] _, completed, _, error in

            try? FileManager.default.removeItem(at: archiveURL)

            guard let self else {
                return
            }

            if let error {

                self.showAlert(
                    title: "Sharing Failed",
                    message: error.localizedDescription
                )

            } else if completed {

                self.showAlert(
                    title: "Export Successful",
                    message: "\(reportCount) report(s) were exported into a ZIP archive."
                )
            }
        }

        present(activity, animated: true)
    }

    // MARK: - Activity Popover

    private func configurePopover(
        for activity: UIActivityViewController
    ) {

        guard let popover = activity.popoverPresentationController else {
            return
        }

        popover.sourceView = view

        popover.sourceRect = CGRect(
            x: view.bounds.midX,
            y: view.bounds.midY,
            width: 1,
            height: 1
        )

        popover.permittedArrowDirections = []
    }

    // MARK: - Type Filter Setup

    private func setupFilterControl() {

        filterControl.selectedSegmentIndex = ReportFilter.all.rawValue
        filterControl.selectedSegmentTintColor = .systemBlue

        filterControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.secondaryLabel],
            for: .normal
        )

        filterControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.white],
            for: .selected
        )

        filterControl.addTarget(
            self,
            action: #selector(reportFilterChanged),
            for: .valueChanged
        )

        filterControl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(filterControl)

        NSLayoutConstraint.activate([

            filterControl.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 12
            ),

            filterControl.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            filterControl.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            ),

            filterControl.heightAnchor.constraint(
                equalToConstant: 36
            )
        ])
    }

    @objc private func reportFilterChanged() {

        selectedReportFilter = ReportFilter(
            rawValue: filterControl.selectedSegmentIndex
        ) ?? .all

        updateSearchResults()
    }

    // MARK: - Date Filter Setup

    private func setupDateFilterControl() {

        dateFilterControl.selectedSegmentIndex =
            ReportDateFilter.allDates.rawValue

        dateFilterControl.selectedSegmentTintColor = .systemBlue

        dateFilterControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.secondaryLabel],
            for: .normal
        )

        dateFilterControl.setTitleTextAttributes(
            [.foregroundColor: UIColor.white],
            for: .selected
        )

        dateFilterControl.addTarget(
            self,
            action: #selector(dateFilterChanged),
            for: .valueChanged
        )

        dateFilterControl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dateFilterControl)

        NSLayoutConstraint.activate([

            dateFilterControl.topAnchor.constraint(
                equalTo: filterControl.bottomAnchor,
                constant: 10
            ),

            dateFilterControl.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            dateFilterControl.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            ),

            dateFilterControl.heightAnchor.constraint(
                equalToConstant: 34
            )
        ])
    }

    @objc private func dateFilterChanged() {

        selectedDateFilter = ReportDateFilter(
            rawValue: dateFilterControl.selectedSegmentIndex
        ) ?? .allDates

        updateSearchResults()
    }

    // MARK: - Sort Menu

    private func setupSortMenu() {

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Options",
            image: UIImage(systemName: "ellipsis.circle"),
            primaryAction: nil,
            menu: createSortMenu()
        )
    }

    private func createSortMenu() -> UIMenu {

        let newest = UIAction(
            title: "Newest First",
            image: UIImage(systemName: "calendar"),
            state: selectedSortOption == .newestFirst ? .on : .off
        ) { [weak self] _ in
            self?.changeSortOption(.newestFirst)
        }

        let oldest = UIAction(
            title: "Oldest First",
            image: UIImage(systemName: "calendar"),
            state: selectedSortOption == .oldestFirst ? .on : .off
        ) { [weak self] _ in
            self?.changeSortOption(.oldestFirst)
        }

        let ascending = UIAction(
            title: "Name (A–Z)",
            image: UIImage(systemName: "text.alignleft"),
            state: selectedSortOption == .nameAscending ? .on : .off
        ) { [weak self] _ in
            self?.changeSortOption(.nameAscending)
        }

        let descending = UIAction(
            title: "Name (Z–A)",
            image: UIImage(systemName: "text.alignright"),
            state: selectedSortOption == .nameDescending ? .on : .off
        ) { [weak self] _ in
            self?.changeSortOption(.nameDescending)
        }

        let sortingMenu = UIMenu(
            title: "Sort Reports",
            children: [
                newest,
                oldest,
                ascending,
                descending
            ]
        )

        let exportAll = UIAction(
            title: "Export All Reports as ZIP",
            image: UIImage(systemName: "archivebox")
        ) { [weak self] _ in
            self?.exportAllReportsAsZIP()
        }

        let exportHistory = UIAction(
            title: "ZIP Export History",
            image: UIImage(systemName: "clock.arrow.circlepath")
        ) { [weak self] _ in
            self?.openZIPExportHistory()
        }

        return UIMenu(
            title: "Report Options",
            children: [
                sortingMenu,
                exportAll,
                exportHistory
            ]
        )
    }
    
    // MARK: - Open ZIP Export History

    private func openZIPExportHistory() {

        let historyVC = ReportZIPExportHistoryViewController()

        historyVC.caseNumber = caseNumber

        navigationController?.pushViewController(
            historyVC,
            animated: true
        )
    }

    private func changeSortOption(_ option: ReportSortOption) {

        selectedSortOption = option
        sortReports()
        updateSearchResults()
        setupSortMenu()
    }

    private func sortReports() {

        switch selectedSortOption {

        case .newestFirst:
            reports.sort {
                $0.creationDate > $1.creationDate
            }

        case .oldestFirst:
            reports.sort {
                $0.creationDate < $1.creationDate
            }

        case .nameAscending:
            reports.sort {
                $0.fileName.localizedCaseInsensitiveCompare(
                    $1.fileName
                ) == .orderedAscending
            }

        case .nameDescending:
            reports.sort {
                $0.fileName.localizedCaseInsensitiveCompare(
                    $1.fileName
                ) == .orderedDescending
            }
        }
    }

    // MARK: - Summary Header

    private func setupSummaryHeader() {

        summaryHeaderView.backgroundColor =
            .secondarySystemGroupedBackground

        summaryHeaderView.layer.cornerRadius = 14
        summaryHeaderView.clipsToBounds = true

        summaryTitleLabel.text = "Report Summary"
        summaryTitleLabel.font = .systemFont(ofSize: 17, weight: .bold)
        summaryTitleLabel.textColor = .label

        let totalCard = makeSummaryCard(
            title: "Total Reports",
            valueLabel: totalReportsValueLabel
        )

        let latestCard = makeSummaryCard(
            title: "Latest Report",
            valueLabel: latestReportValueLabel
        )

        let storageCard = makeSummaryCard(
            title: "Storage Used",
            valueLabel: storageSizeValueLabel
        )

        let stack = UIStackView(
            arrangedSubviews: [
                totalCard,
                latestCard,
                storageCard
            ]
        )

        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.alignment = .fill
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        summaryHeaderView.addSubview(summaryTitleLabel)
        summaryHeaderView.addSubview(stack)

        summaryTitleLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            summaryTitleLabel.topAnchor.constraint(
                equalTo: summaryHeaderView.topAnchor,
                constant: 14
            ),

            summaryTitleLabel.leadingAnchor.constraint(
                equalTo: summaryHeaderView.leadingAnchor,
                constant: 16
            ),

            summaryTitleLabel.trailingAnchor.constraint(
                equalTo: summaryHeaderView.trailingAnchor,
                constant: -16
            ),

            stack.topAnchor.constraint(
                equalTo: summaryTitleLabel.bottomAnchor,
                constant: 12
            ),

            stack.leadingAnchor.constraint(
                equalTo: summaryHeaderView.leadingAnchor,
                constant: 12
            ),

            stack.trailingAnchor.constraint(
                equalTo: summaryHeaderView.trailingAnchor,
                constant: -12
            ),

            stack.bottomAnchor.constraint(
                equalTo: summaryHeaderView.bottomAnchor,
                constant: -12
            )
        ])

        summaryHeaderView.frame = CGRect(
            x: 0,
            y: 0,
            width: tableView.bounds.width,
            height: 150
        )

        tableView.tableHeaderView = summaryHeaderView
        updateReportSummary()
    }

    private func makeSummaryCard(
        title: String,
        valueLabel: UILabel
    ) -> UIView {

        let card = UIView()

        card.backgroundColor = .tertiarySystemGroupedBackground
        card.layer.cornerRadius = 10
        card.clipsToBounds = true

        let titleLabel = UILabel()

        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 11, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 2

        valueLabel.text = "—"
        valueLabel.font = .systemFont(ofSize: 16, weight: .bold)
        valueLabel.textColor = .label
        valueLabel.textAlignment = .center
        valueLabel.numberOfLines = 2
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.7

        let stack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                valueLabel
            ]
        )

        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(stack)

        NSLayoutConstraint.activate([

            stack.centerYAnchor.constraint(
                equalTo: card.centerYAnchor
            ),

            stack.leadingAnchor.constraint(
                equalTo: card.leadingAnchor,
                constant: 5
            ),

            stack.trailingAnchor.constraint(
                equalTo: card.trailingAnchor,
                constant: -5
            ),

            stack.topAnchor.constraint(
                greaterThanOrEqualTo: card.topAnchor,
                constant: 8
            ),

            stack.bottomAnchor.constraint(
                lessThanOrEqualTo: card.bottomAnchor,
                constant: -8
            )
        ])

        return card
    }

    private func updateReportSummary() {

        totalReportsValueLabel.text = "\(reports.count)"

        if let latest = reports.max(
            by: { $0.creationDate < $1.creationDate }
        ) {

            latestReportValueLabel.text = dateFormatter.string(
                from: latest.creationDate
            )

        } else {
            latestReportValueLabel.text = "—"
        }

        let totalBytes = reports.reduce(Int64(0)) { total, report in

            let attributes = try? FileManager.default.attributesOfItem(
                atPath: report.url.path
            )

            let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0

            return total + size
        }

        storageSizeValueLabel.text = ByteCountFormatter.string(
            fromByteCount: totalBytes,
            countStyle: .file
        )
    }

    // MARK: - Reports Folder

    private func reportsFolderURL() -> URL? {

        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }

        return documentsURL.appendingPathComponent(
            "EvidenceVerificationReports",
            isDirectory: true
        )
    }

    // MARK: - Table View Setup

    private func setupTableView() {

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "ReportCell"
        )

        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 150

        view.addSubview(tableView)

        tableViewBottomConstraint =
            tableView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            )

        selectionTableBottomConstraint =
            tableView.bottomAnchor.constraint(
                equalTo: selectionToolbarScrollView.topAnchor
            )

        NSLayoutConstraint.activate([

            tableView.topAnchor.constraint(
                equalTo: dateFilterControl.bottomAnchor,
                constant: 12
            ),

            tableView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            tableView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            tableViewBottomConstraint
        ])
    }

    // MARK: - Empty Label

    private func setupEmptyLabel() {

        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.font = .systemFont(ofSize: 16)
        emptyLabel.textColor = .secondaryLabel

        tableView.backgroundView = emptyLabel
    }

    // MARK: - Load Reports

    private func loadReports() {

        guard let folderURL = reportsFolderURL() else {

            reports = []
            selectedReportPaths.removeAll()
            updateSearchResults()
            return
        }

        let currentCase = caseNumber.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !currentCase.isEmpty else {

            reports = []
            selectedReportPaths.removeAll()
            updateSearchResults()
            return
        }

        do {

            try FileManager.default.createDirectory(
                at: folderURL,
                withIntermediateDirectories: true
            )

            let urls = try FileManager.default.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: [
                    .creationDateKey,
                    .contentTypeKey
                ],
                options: [.skipsHiddenFiles]
            )

            reports = urls.compactMap { url in

                guard
                    url.pathExtension.lowercased() == "pdf",
                    let document = PDFDocument(url: url),
                    document.pageCount > 0,
                    let pdfText = document.string,
                    pdfText.localizedCaseInsensitiveContains(currentCase)
                else {
                    return nil
                }

                let attributes = try? FileManager.default.attributesOfItem(
                    atPath: url.path
                )

                let creationDate =
                    attributes?[.creationDate] as? Date ?? Date()

                return ReportItem(
                    url: url,
                    creationDate: creationDate,
                    reportType: detectReportType(
                        from: url,
                        pdfText: pdfText
                    ),
                    reportID: extractReportID(from: pdfText)
                )
            }

            let availablePaths = Set(
                reports.map { $0.url.path }
            )

            selectedReportPaths.formIntersection(availablePaths)

            sortReports()
            updateSearchResults()

        } catch {

            print("Could not load reports: \(error)")

            reports = []
            selectedReportPaths.removeAll()

            updateSearchResults()
        }
    }

    // MARK: - Empty State

    private func updateEmptyState() {

        if reports.isEmpty {

            emptyLabel.text = """
            No Verification Reports

            No PDF reports have been generated
            for Case \(caseNumber) yet.
            """

            emptyLabel.isHidden = false

        } else if filteredReports.isEmpty {

            if !searchText.isEmpty {

                emptyLabel.text = """
                No Matching Reports

                No reports match your search.
                Try another search term.
                """

            } else if selectedDateFilter != .allDates {

                emptyLabel.text = """
                No Reports in This Date Range

                Try selecting another date range.
                """

            } else {

                switch selectedReportFilter {

                case .all:
                    emptyLabel.text =
                        "No reports match your current filters."

                case .history:
                    emptyLabel.text =
                        "No History Reports match your current filters."

                case .statistics:
                    emptyLabel.text =
                        "No Statistics Reports match your current filters."
                }
            }

            emptyLabel.isHidden = false

        } else {
            emptyLabel.isHidden = true
        }
    }

    // MARK: - Open Report

    private func openReport(_ report: ReportItem) {

        guard isPreviewAvailable(for: report) else {

            showAlert(
                title: "Report Unavailable",
                message: "This PDF report could not be opened."
            )

            loadReports()
            return
        }

        let preview = EvidenceVerificationPDFPreviewViewController()
        preview.pdfURL = report.url

        navigationController?.pushViewController(
            preview,
            animated: true
        )
    }

    private func openReportPreview(_ report: ReportItem) {

        guard isPreviewAvailable(for: report) else {

            showAlert(
                title: "Preview Unavailable",
                message: "This PDF report is missing or invalid."
            )

            loadReports()
            return
        }

        let preview = EvidenceVerificationPDFPreviewViewController()
        preview.pdfURL = report.url

        navigationController?.pushViewController(
            preview,
            animated: true
        )
    }

    // MARK: - Individual Share

    private func shareReport(_ report: ReportItem) {

        guard isPreviewAvailable(for: report) else {

            showAlert(
                title: "Report Unavailable",
                message: "This PDF report could not be shared."
            )

            loadReports()
            return
        }

        let activity = UIActivityViewController(
            activityItems: [report.url],
            applicationActivities: nil
        )

        configurePopover(for: activity)
        present(activity, animated: true)
    }

    // MARK: - Rename Report

    private func showRenameAlert(for report: ReportItem) {

        let alert = UIAlertController(
            title: "Rename Report",
            message: "Enter a new name for this PDF report.",
            preferredStyle: .alert
        )

        alert.addTextField { field in
            field.text = report.fileName
            field.placeholder = "Report filename"
            field.autocapitalizationType = .sentences
            field.clearButtonMode = .whileEditing
        }

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(title: "Rename", style: .default) {
                [weak self, weak alert] _ in

                guard
                    let self,
                    let name = alert?.textFields?.first?.text
                else {
                    return
                }

                self.renameReport(
                    report,
                    newName: name
                )
            }
        )

        present(alert, animated: true)
    }

    private func renameReport(
        _ report: ReportItem,
        newName: String
    ) {

        var cleanName = newName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if cleanName.lowercased().hasSuffix(".pdf") {
            cleanName = String(cleanName.dropLast(4))
        }

        cleanName = cleanName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let invalidCharacters = CharacterSet(
            charactersIn: "/\\:"
        )

        guard
            !cleanName.isEmpty,
            cleanName.rangeOfCharacter(
                from: invalidCharacters
            ) == nil,
            !cleanName.contains("\0"),
            cleanName != ".",
            cleanName != ".."
        else {

            showAlert(
                title: "Invalid Filename",
                message: "Please enter a valid filename without invalid characters."
            )

            return
        }

        guard let folderURL = reportsFolderURL() else {
            return
        }

        let destination = folderURL.appendingPathComponent(
            cleanName + ".pdf"
        )

        do {

            let contents = try FileManager.default.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: nil
            )

            let duplicate = contents.contains { existingURL in

                let sameFile =
                    existingURL.standardizedFileURL ==
                    report.url.standardizedFileURL

                let sameName =
                    existingURL.lastPathComponent
                        .localizedCaseInsensitiveCompare(
                            destination.lastPathComponent
                        ) == .orderedSame

                return sameName && !sameFile
            }

            guard !duplicate else {

                showAlert(
                    title: "Name Already Exists",
                    message: "A report with this filename already exists."
                )

                return
            }

            if destination.standardizedFileURL ==
                report.url.standardizedFileURL {

                showAlert(
                    title: "No Changes",
                    message: "The report already has this filename."
                )

                return
            }

            try FileManager.default.moveItem(
                at: report.url,
                to: destination
            )

            thumbnailCache.removeObject(
                forKey: report.url.path as NSString
            )

            loadReports()

            showAlert(
                title: "Report Renamed",
                message: "The PDF report was renamed successfully."
            )

        } catch {

            showAlert(
                title: "Rename Failed",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - Individual Delete

    private func confirmDeleteReport(at indexPath: IndexPath) {

        guard filteredReports.indices.contains(indexPath.row) else {
            return
        }

        let report = filteredReports[indexPath.row]

        let alert = UIAlertController(
            title: "Delete Report?",
            message: "Are you sure you want to permanently delete \(report.fileName)?",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(title: "Delete", style: .destructive) {
                [weak self] _ in

                self?.deleteReport(report)
            }
        )

        present(alert, animated: true)
    }

    private func deleteReport(_ report: ReportItem) {

        do {

            try FileManager.default.removeItem(at: report.url)

            thumbnailCache.removeObject(
                forKey: report.url.path as NSString
            )

            selectedReportPaths.remove(report.url.path)

            loadReports()

            showAlert(
                title: "Report Deleted",
                message: "The PDF report was deleted successfully."
            )

        } catch {

            showAlert(
                title: "Delete Failed",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - Alert

    private func showAlert(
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
}

// MARK: - Search Results

extension EvidenceVerificationReportsViewController:
    UISearchResultsUpdating {

    func updateSearchResults(
        for searchController: UISearchController
    ) {
        updateSearchResults()
    }
}

// MARK: - Table View

extension EvidenceVerificationReportsViewController:
    UITableViewDataSource,
    UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        return filteredReports.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "ReportCell",
            for: indexPath
        )

        let report = filteredReports[indexPath.row]

        let previewAvailable = isPreviewAvailable(for: report)
        let document = PDFDocument(url: report.url)
        let pageCount = document?.pageCount ?? 0

        let attributes = try? FileManager.default.attributesOfItem(
            atPath: report.url.path
        )

        let fileSize =
            (attributes?[.size] as? NSNumber)?.int64Value ?? 0

        let formattedSize = ByteCountFormatter.string(
            fromByteCount: fileSize,
            countStyle: .file
        )

        var content = cell.defaultContentConfiguration()

        if let image = thumbnail(for: report) {
            content.image = image
        } else {
            content.image = UIImage(
                systemName: "doc.richtext.fill"
            )
        }

        content.imageProperties.maximumSize = CGSize(
            width: 76,
            height: 96
        )

        content.imageProperties.cornerRadius = 5
        content.imageProperties.tintColor = .systemRed

        content.text = report.fileName

        content.textProperties.font = .systemFont(
            ofSize: 15,
            weight: .semibold
        )

        let typeText = report.reportType == .history
            ? "History Report"
            : "Statistics Report"

        content.secondaryText = """
        \(typeText)
        Report ID: \(report.reportID)
        Case Number: \(caseNumber)
        \(formattedSize)  •  \(pageCount) pages
        Generated: \(dateFormatter.string(from: report.creationDate))
        \(previewStatusText(for: report))
        """

        content.secondaryTextProperties.font = .systemFont(ofSize: 12)

        content.secondaryTextProperties.color = previewAvailable
            ? .secondaryLabel
            : .systemRed

        content.secondaryTextProperties.numberOfLines = 0

        cell.contentConfiguration = content

        let previewButton = UIButton(type: .system)

        previewButton.frame = CGRect(
            x: 0,
            y: 0,
            width: 44,
            height: 44
        )

        previewButton.setImage(
            UIImage(systemName: "eye"),
            for: .normal
        )

        previewButton.tintColor = previewAvailable
            ? .systemBlue
            : .systemGray

        previewButton.isEnabled = previewAvailable
        previewButton.accessibilityLabel = "Preview PDF"

        previewButton.addAction(
            UIAction { [weak self] _ in
                self?.openReportPreview(report)
            },
            for: .touchUpInside
        )

        if isSelectionMode {
            cell.accessoryView = nil
            cell.accessoryType = .none
        } else {
            cell.accessoryView = previewButton
            cell.accessoryType = .none
        }

        cell.backgroundColor = .clear

        return cell
    }

    // MARK: - Row Selection

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        guard filteredReports.indices.contains(indexPath.row) else {
            return
        }

        let report = filteredReports[indexPath.row]

        if isSelectionMode {

            selectedReportPaths.insert(report.url.path)
            updateSelectionToolbar()
            return
        }

        tableView.deselectRow(
            at: indexPath,
            animated: true
        )

        let details = EvidenceVerificationReportDetailsViewController()

        details.pdfURL = report.url
        details.caseNumber = caseNumber

        navigationController?.pushViewController(
            details,
            animated: true
        )
    }

    func tableView(
        _ tableView: UITableView,
        didDeselectRowAt indexPath: IndexPath
    ) {

        guard
            isSelectionMode,
            filteredReports.indices.contains(indexPath.row)
        else {
            return
        }

        let report = filteredReports[indexPath.row]

        selectedReportPaths.remove(report.url.path)
        updateSelectionToolbar()
    }

    // MARK: - Leading Swipe Actions

    func tableView(
        _ tableView: UITableView,
        leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {

        guard
            !isSelectionMode,
            filteredReports.indices.contains(indexPath.row)
        else {
            return nil
        }

        let rename = UIContextualAction(
            style: .normal,
            title: "Rename"
        ) { [weak self] _, _, completion in

            guard
                let self,
                self.filteredReports.indices.contains(indexPath.row)
            else {
                completion(false)
                return
            }

            let report = self.filteredReports[indexPath.row]

            completion(true)
            self.showRenameAlert(for: report)
        }

        rename.image = UIImage(systemName: "pencil")
        rename.backgroundColor = .systemBlue

        let share = UIContextualAction(
            style: .normal,
            title: "Share"
        ) { [weak self] _, _, completion in

            guard
                let self,
                self.filteredReports.indices.contains(indexPath.row)
            else {
                completion(false)
                return
            }

            let report = self.filteredReports[indexPath.row]

            completion(true)
            self.shareReport(report)
        }

        share.image = UIImage(systemName: "square.and.arrow.up")
        share.backgroundColor = .systemGreen

        return UISwipeActionsConfiguration(
            actions: [rename, share]
        )
    }

    // MARK: - Trailing Swipe Actions

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {

        guard
            !isSelectionMode,
            filteredReports.indices.contains(indexPath.row)
        else {
            return nil
        }

        let delete = UIContextualAction(
            style: .destructive,
            title: "Delete"
        ) { [weak self] _, _, completion in

            completion(true)
            self?.confirmDeleteReport(at: indexPath)
        }

        delete.image = UIImage(systemName: "trash")

        return UISwipeActionsConfiguration(
            actions: [delete]
        )
    }
}
